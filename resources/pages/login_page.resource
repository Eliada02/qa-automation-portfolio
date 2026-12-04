*** Settings ***
Documentation       Page object: Login page.
Resource            ../common.resource


*** Variables ***
${LOGIN_USERNAME}       id=user-name
${LOGIN_PASSWORD}       id=password
${LOGIN_BUTTON}         id=login-button
${LOGIN_ERROR}          css=[data-test="error"]
${BURGER_MENU}          id=react-burger-menu-btn
${LOGOUT_LINK}          id=logout_sidebar_link


*** Keywords ***
Login As
    [Arguments]    ${username}    ${password}=${VALID_PASSWORD}
    Input Text    ${LOGIN_USERNAME}    ${username}
    Input Password    ${LOGIN_PASSWORD}    ${password}
    Click Button    ${LOGIN_BUTTON}

Login Error Should Be
    [Arguments]    ${expected_message}
    Wait Until Element Is Visible    ${LOGIN_ERROR}
    Element Text Should Be    ${LOGIN_ERROR}    ${expected_message}

Login Should Fail With Error
    [Documentation]    Template keyword for data-driven negative login cases.
    [Arguments]    ${username}    ${password}    ${expected_message}
    Go To    ${BASE_URL}
    Login As    ${username}    ${password}
    Login Error Should Be    ${expected_message}
    Location Should Be    ${BASE_URL}/

Logout
    Click Button    ${BURGER_MENU}
    Wait Until Element Stops Moving    ${LOGOUT_LINK}
    Click Element    ${LOGOUT_LINK}

Login Page Should Be Open
    Wait Until Element Is Visible    ${LOGIN_BUTTON}
    Location Should Be    ${BASE_URL}/
