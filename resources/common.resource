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

Wait Until Element Stops Moving
    [Documentation]    Waits until an element is no longer animating (e.g. a sliding menu).
    ...    Clicking an element while it moves can make the click land on the wrong spot.
    [Arguments]    ${locator}
    Wait Until Element Is Visible    ${locator}
    Wait Until Keyword Succeeds    5s    100ms    Element Position Should Be Stable    ${locator}

Element Position Should Be Stable
    [Arguments]    ${locator}
    ${element}=    Get WebElement    ${locator}
    ${moved}=    Execute Async Javascript
    ...    const el = arguments[0], done = arguments[arguments.length - 1];
    ...    const a = el.getBoundingClientRect();
    ...    setTimeout(() => { const b = el.getBoundingClientRect(); done(a.x !== b.x || a.y !== b.y); }, 150);
    ...    ARGUMENTS    ${element}
    Should Not Be True    ${moved}    msg=Element is still moving
