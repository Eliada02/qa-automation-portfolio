*** Settings ***
Documentation       Shared setup for all UI tests: browser, base URL, viewport.
Library             SeleniumLibrary    timeout=10s    run_on_failure=Capture Page Screenshot
Library             Collections
Library             String


*** Variables ***
${BASE_URL}             https://www.saucedemo.com
${BROWSER}              chrome
${VIEWPORT}             desktop
&{VIEWPORTS}            desktop=1366,900    mobile=390,844
${VALID_PASSWORD}       secret_sauce


*** Keywords ***
Open Sauce Demo
    [Documentation]    Opens the app in the selected browser and viewport (desktop or mobile).
    Open Browser    ${BASE_URL}    ${BROWSER}
    ${size}=    Get From Dictionary    ${VIEWPORTS}    ${VIEWPORT}
    @{width_height}=    Split String    ${size}    ,
    Set Window Size    ${width_height}[0]    ${width_height}[1]

Open Sauce Demo And Login As
    [Arguments]    ${username}
    Open Sauce Demo
    Input Text    id=user-name    ${username}
    Input Password    id=password    ${VALID_PASSWORD}
    Click Button    id=login-button
    Wait Until Location Contains    /inventory.html
    Wait Until Element Is Visible    css=.inventory_list
