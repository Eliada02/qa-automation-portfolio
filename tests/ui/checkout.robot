*** Settings ***
Documentation       Cart, sorting and checkout: the revenue-critical user journey.
...                 Risk: HIGH. A defect here directly blocks sales.
Resource            ../../resources/pages/cart_checkout_page.resource

Test Teardown       Close Browser
Test Tags           ui    checkout


*** Test Cases ***
Complete Purchase End To End
    [Documentation]    Critical path: login -> add 2 products -> cart -> checkout -> verify totals -> finish.
    [Tags]    smoke    critical    e2e
    Open Sauce Demo And Login As    standard_user
    Add Product To Cart    sauce-labs-backpack
    Add Product To Cart    sauce-labs-bike-light
    Cart Badge Should Show    2
    Go To Cart
    Cart Should Contain Product    Sauce Labs Backpack
    Cart Should Contain Product    Sauce Labs Bike Light
    Start Checkout
    Fill Checkout Information    Test    User    1001
    Checkout Overview Should Be Open
    Overview Totals Should Be Correct
    Finish Order
    Order Should Be Complete
    Cart Badge Should Not Be Visible

Adding And Removing Products Updates Cart Badge
    [Tags]    smoke
    Open Sauce Demo And Login As    standard_user
    Add Product To Cart    sauce-labs-backpack
    Cart Badge Should Show    1
    Add Product To Cart    sauce-labs-onesie
    Cart Badge Should Show    2
    Remove Product From Cart    sauce-labs-backpack
    Cart Badge Should Show    1
    Remove Product From Cart    sauce-labs-onesie
    Cart Badge Should Not Be Visible

Cart Keeps Products After Page Reload
    [Tags]    edge-case
    Open Sauce Demo And Login As    standard_user
    Add Product To Cart    sauce-labs-fleece-jacket
    Reload Page
    Cart Badge Should Show    1
    Go To Cart
    Cart Should Contain Product    Sauce Labs Fleece Jacket

Checkout Form Validates Required Fields
    [Tags]    negative
    [Setup]    Open Sauce Demo And Login As    standard_user
    [Template]    Checkout Should Fail With Error
    ${EMPTY}    User        1001        Error: First Name is required
    Test        ${EMPTY}    1001        Error: Last Name is required
    Test        User        ${EMPTY}    Error: Postal Code is required

Products Can Be Sorted By Price And Name
    [Tags]    regression
    Open Sauce Demo And Login As    standard_user
    Sort Products By    lohi
    Prices Should Be Sorted
    Sort Products By    hilo
    Prices Should Be Sorted    descending=${TRUE}
    Sort Products By    za
    Names Should Be Sorted    descending=${TRUE}
    Sort Products By    az
    Names Should Be Sorted

Problem User Can Sort Products By Price
    [Documentation]    KNOWN DEFECT: sorting has no effect for problem_user.
    ...    Kept in the suite to detect when the fix is deployed.
    [Tags]    regression    known-defect
    Open Sauce Demo And Login As    problem_user
    Sort Products By    lohi
    Prices Should Be Sorted

Problem User Can Complete Checkout Information
    [Documentation]    KNOWN DEFECT: Last Name input does not keep its value for problem_user,
    ...    so checkout is blocked.
    [Tags]    critical    known-defect
    Open Sauce Demo And Login As    problem_user
    Add Product To Cart    sauce-labs-backpack
    Go To Cart
    Start Checkout
    Fill Checkout Information    Test    User    1001
    Checkout Overview Should Be Open
