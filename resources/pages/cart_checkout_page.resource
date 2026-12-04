*** Settings ***
Documentation       Page objects: Cart, Checkout information, Overview, Complete.
Resource            inventory_page.resource


*** Variables ***
${CHECKOUT_BUTTON}      id=checkout
${FIRST_NAME_INPUT}     id=first-name
${LAST_NAME_INPUT}      id=last-name
${POSTAL_CODE_INPUT}    id=postal-code
${CONTINUE_BUTTON}      id=continue
${FINISH_BUTTON}        id=finish
${CHECKOUT_ERROR}       css=[data-test="error"]
${SUBTOTAL_LABEL}       css=.summary_subtotal_label
${TAX_LABEL}            css=.summary_tax_label
${TOTAL_LABEL}          css=.summary_total_label
${COMPLETE_HEADER}      css=.complete-header


*** Keywords ***
Go To Cart
    Wait Until Element Is Visible    ${CART_LINK}
    Click Element    ${CART_LINK}
    Wait Until Location Contains    /cart.html

Cart Should Contain Product
    [Arguments]    ${product_name}
    Page Should Contain Element    xpath=//div[@class="inventory_item_name" and text()="${product_name}"]

Start Checkout
    Wait Until Element Is Visible    ${CHECKOUT_BUTTON}
    Click Button    ${CHECKOUT_BUTTON}
    Wait Until Location Contains    /checkout-step-one.html

Fill Checkout Information
    [Documentation]    Locator variables use the _INPUT suffix on purpose: Robot Framework variable
    ...    names are case-insensitive, so ${FIRST_NAME} would be shadowed by the ${first_name} argument.
    [Arguments]    ${first_name}    ${last_name}    ${postal_code}
    Input Text    ${FIRST_NAME_INPUT}    ${first_name}
    Input Text    ${LAST_NAME_INPUT}    ${last_name}
    Input Text    ${POSTAL_CODE_INPUT}    ${postal_code}
    Click Element    ${CONTINUE_BUTTON}

Checkout Overview Should Be Open
    Wait Until Location Contains    /checkout-step-two.html

Checkout Should Fail With Error
    [Documentation]    Template keyword for data-driven form validation cases.
    ...    The form is opened through the UI (cart -> Checkout), not with a deep link:
    ...    on this site a deep link is served by a GitHub Pages 404 page that redirects
    ...    with JavaScript, so the page loads twice and typing can be lost.
    [Arguments]    ${first_name}    ${last_name}    ${postal_code}    ${expected_message}
    Go To Cart
    Start Checkout
    Wait Until Element Is Visible    ${FIRST_NAME_INPUT}
    Fill Checkout Information    ${first_name}    ${last_name}    ${postal_code}
    Wait Until Element Is Visible    ${CHECKOUT_ERROR}
    Element Text Should Be    ${CHECKOUT_ERROR}    ${expected_message}
    Location Should Contain    /checkout-step-one.html

Get Amount From Label
    [Documentation]    "Item total: $39.98" -> 39.98
    [Arguments]    ${locator}
    ${text}=    Get Text    ${locator}
    ${amount}=    Fetch From Right    ${text}    $
    ${amount}=    Convert To Number    ${amount}
    RETURN    ${amount}

Overview Totals Should Be Correct
    [Documentation]    Business rule: subtotal = sum of item prices, total = subtotal + tax.
    ${prices}=    Get Product Prices
    ${expected_subtotal}=    Evaluate    round(sum($prices), 2)
    ${subtotal}=    Get Amount From Label    ${SUBTOTAL_LABEL}
    ${tax}=    Get Amount From Label    ${TAX_LABEL}
    ${total}=    Get Amount From Label    ${TOTAL_LABEL}
    Should Be Equal As Numbers    ${subtotal}    ${expected_subtotal}    msg=Subtotal does not match item prices
    ${expected_total}=    Evaluate    round($subtotal + $tax, 2)
    Should Be Equal As Numbers    ${total}    ${expected_total}    msg=Total is not subtotal + tax

Finish Order
    Click Element    ${FINISH_BUTTON}

Order Should Be Complete
    Wait Until Location Contains    /checkout-complete.html
    Element Text Should Be    ${COMPLETE_HEADER}    Thank you for your order!
