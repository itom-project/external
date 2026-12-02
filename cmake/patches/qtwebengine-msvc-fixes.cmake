# Source fixes for building QtWebEngine (Chromium) with MSVC >= 19.5x
# (Visual Studio 2026, toolset v145). Chromium is normally built with clang-cl and
# libc++; the fixes below make the affected code valid for MSVC and its STL as well.
#
# Usage: cmake -DQTWEBENGINE_SOURCE_DIR=<qtwebengine sources> -P <this file>
#
# Every fix replaces an exact piece of code. The script is idempotent: a fix that is
# already applied, or whose code is not found (e.g. fixed upstream in a newer
# QtWebEngine), is skipped.

set(_chromium "${QTWEBENGINE_SOURCE_DIR}/src/3rdparty/chromium")

# _qtwe_fix(<file relative to chromium> <old> <new> <description>)
function(_qtwe_fix rel_file old new description)
  set(_file "${_chromium}/${rel_file}")
  if(NOT EXISTS "${_file}")
    message(STATUS "QtWebEngine MSVC fix '${description}': ${rel_file} not found, skipped.")
    return()
  endif()
  file(READ "${_file}" _content)
  # the checkout may use CRLF line endings (git core.autocrlf)
  string(FIND "${_content}" "\r\n" _crlf)
  if(NOT _crlf EQUAL -1)
    string(REPLACE "\n" "\r\n" old "${old}")
    string(REPLACE "\n" "\r\n" new "${new}")
  endif()
  string(FIND "${_content}" "${old}" _pos)
  if(_pos EQUAL -1)
    message(STATUS "QtWebEngine MSVC fix '${description}': not needed (already applied or changed upstream).")
    return()
  endif()
  string(REPLACE "${old}" "${new}" _content "${_content}")
  file(WRITE "${_file}" "${_content}")
  message(STATUS "QtWebEngine MSVC fix '${description}': applied.")
endfunction()

# 1. dav1d: compat/msvc/stdatomic.h contains
#      #if defined(__clang__) && __has_include_next(<stdatomic.h>)
#    dav1d is compiled with /std:c11, i.e. with MSVC's conforming preprocessor, which
#    parses __has_include_next(...) even if defined(__clang__) is false. MSVC does not
#    define __has_include_next: C7780 / C1017. Nest the check (logic for clang unchanged).
_qtwe_fix("third_party/dav1d/libdav1d/include/compat/msvc/stdatomic.h"
"#if defined(__clang__) && __has_include_next(<stdatomic.h>)
   /* use the clang stdatomic.h with clang-cl*/
#  include_next <stdatomic.h>
#else /* ! stdatomic.h */"
"#if defined(__clang__)
#  if __has_include_next(<stdatomic.h>)
#    define DAV1D_MSVC_USE_CLANG_STDATOMIC 1
#  endif
#endif
#if defined(DAV1D_MSVC_USE_CLANG_STDATOMIC)
   /* use the clang stdatomic.h with clang-cl*/
#  include_next <stdatomic.h>
#else /* ! stdatomic.h */"
  "dav1d stdatomic.h __has_include_next")

# 2. content/browser/cookie_store/cookie_store_manager.cc uses the address of the
#    standard library member function std::unique_ptr<T>::operator* as projection of
#    std::ranges::find. Taking the address of std library member functions is not
#    portable; MSVC's STL rejects it (C3889). Use an equivalent lambda instead.
_qtwe_fix("content/browser/cookie_store/cookie_store_manager.cc"
"    auto existing_subscription_it = std::ranges::find(
        subscriptions, *new_subscription,
        &std::unique_ptr<CookieChangeSubscription>::operator*);"
"    auto existing_subscription_it = std::ranges::find(
        subscriptions, *new_subscription,
        [](const std::unique_ptr<CookieChangeSubscription>& p)
            -> const CookieChangeSubscription& { return *p; });"
  "cookie_store_manager.cc ranges::find projection (1)")
_qtwe_fix("content/browser/cookie_store/cookie_store_manager.cc"
"    auto target_subscription_it = std::ranges::find(
        target_subscriptions, *subscription,
        &std::unique_ptr<CookieChangeSubscription>::operator*);"
"    auto target_subscription_it = std::ranges::find(
        target_subscriptions, *subscription,
        [](const std::unique_ptr<CookieChangeSubscription>& p)
            -> const CookieChangeSubscription& { return *p; });"
  "cookie_store_manager.cc ranges::find projection (2)")

# 3. content/browser/file_system_access/file_system_access_manager_impl.h:
#    DoFileSystemOperation() has a parameter pack 'args'; the lambda inside declares
#    its own parameter pack with the same name 'args'. MSVC mixes up both packs
#    (C3528: pack expansion does not match 'CallbackArgs'). Rename the lambda's pack.
_qtwe_fix("content/browser/file_system_access/file_system_access_manager_impl.h"
"           CallbackArgs... args) {
          runner->PostTask(
              FROM_HERE,
              base::BindOnce(callback, std::forward<CallbackArgs>(args)...));"
"           CallbackArgs... callback_args) {
          runner->PostTask(
              FROM_HERE,
              base::BindOnce(callback,
                             std::forward<CallbackArgs>(callback_args)...));"
  "file_system_access_manager_impl.h shadowed parameter pack")

# 4. components/autofill/content/browser/content_autofill_driver.cc: same problem as
#    in 3. in RouteToAgent() and RouteToManager() (lambda parameter pack 'args'
#    shadows the function parameter pack 'args'; C3528). Rename the lambda's packs.
_qtwe_fix("components/autofill/content/browser/content_autofill_driver.cc"
"      [&agent_fun](autofill::AutofillDriver& target, AgentArgs... args) {"
"      [&agent_fun](autofill::AutofillDriver& target, AgentArgs... agent_args) {"
  "content_autofill_driver.cc shadowed parameter pack (agent, 1/2)")
_qtwe_fix("components/autofill/content/browser/content_autofill_driver.cc"
"        (agent.*agent_fun)(std::forward<AgentArgs>(args)...);"
"        (agent.*agent_fun)(std::forward<AgentArgs>(agent_args)...);"
  "content_autofill_driver.cc shadowed parameter pack (agent, 2/2)")
_qtwe_fix("components/autofill/content/browser/content_autofill_driver.cc"
"      [&manager_fun](autofill::AutofillDriver& target, ManagerArgs... args) {
        AutofillManager& manager = target.GetAutofillManager();
        (manager.*
         manager_fun)(WithNewVersion(std::forward<ManagerArgs>(args))...);"
"      [&manager_fun](autofill::AutofillDriver& target,
                     ManagerArgs... manager_args) {
        AutofillManager& manager = target.GetAutofillManager();
        (manager.*manager_fun)(
            WithNewVersion(std::forward<ManagerArgs>(manager_args))...);"
  "content_autofill_driver.cc shadowed parameter pack (manager)")
