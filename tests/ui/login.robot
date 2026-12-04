*** Settings ***
Documentation       Login and access control.
...                 Risk: HIGH. If login breaks, no user can reach any other feature.
Resource            ../../resources/pages/login_page.resource
Resource            ../../resources/pages/inventory_page.resource

Test Setup          Open Sauce Demo
Test Teardown       Close Browser
Test Tags           ui    login


*** Test Cases ***
Standard User Can Log In
    [Tags]    smoke    critical
    Login As    standard_user
    Inventory Page Should Be Open

Locked Out User Is Blocked With Clear Message
    [Tags]    critical
    Login As    locked_out_user
    Login Error Should Be    Epic sadface: Sorry, this user has been locked out.

Invalid Login Attempts Show Correct Validation
    [Documentation]    Data-driven negative cases: empty fields, wrong password,
    ...    case sensitivity and a basic injection-style input.
    [Tags]    negative
    [Template]    Login Should Fail With Error
    ${EMPTY}            secret_sauce    Epic sadface: Username is required
    standard_user       ${EMPTY}        Epic sadface: Password is required
    standard_user       wrong_pass      Epic sadface: Username and password do not match any user in this service
    STANDARD_USER       secret_sauce    Epic sadface: Username and password do not match any user in this service
    ' OR 1=1 --         secret_sauce    Epic sadface: Username and password do not match any user in this service

User Can Log Out
    [Tags]    smoke
    Login As    standard_user
    Inventory Page Should Be Open
    Logout
    Login Page Should Be Open

Protected Page Cannot Be Opened Without Login
    [Documentation]    Access control: deep link to inventory must redirect to login.
    [Tags]    security
    Go To    ${BASE_URL}/inventory.html
    Wait Until Element Is Visible    ${LOGIN_ERROR}
    Element Should Contain    ${LOGIN_ERROR}    You can only access '/inventory.html' when you are logged in

Back Button After Logout Does Not Restore Session
    [Tags]    security    edge-case
    Login As    standard_user
    Inventory Page Should Be Open
    Logout
    Go Back
    Reload Page
    Login Page Should Be Open
