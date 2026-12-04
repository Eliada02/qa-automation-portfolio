*** Settings ***
Documentation       Page object: Products (inventory) page.
Resource            ../common.resource


*** Variables ***
${INVENTORY_TITLE}      css=.title
${CART_BADGE}           css=.shopping_cart_badge
${CART_LINK}            css=.shopping_cart_link
${SORT_DROPDOWN}        css=.product_sort_container
${ITEM_PRICES}          css=.inventory_item_price
${ITEM_NAMES}           css=.inventory_item_name


*** Keywords ***
Inventory Page Should Be Open
    Wait Until Location Contains    /inventory.html
    Wait Until Element Is Visible    ${INVENTORY_TITLE}
    Element Text Should Be    ${INVENTORY_TITLE}    Products

Add Product To Cart
    [Documentation]    product_id example: sauce-labs-backpack
    [Arguments]    ${product_id}
    Click Button    id=add-to-cart-${product_id}

Remove Product From Cart
    [Arguments]    ${product_id}
    Click Button    id=remove-${product_id}

Cart Badge Should Show
    [Arguments]    ${count}
    Wait Until Element Is Visible    ${CART_BADGE}
    Element Text Should Be    ${CART_BADGE}    ${count}

Cart Badge Should Not Be Visible
    Page Should Not Contain Element    ${CART_BADGE}

Sort Products By
    [Documentation]    value: az | za | lohi | hilo
    [Arguments]    ${value}
    Wait Until Element Is Visible    ${SORT_DROPDOWN}
    Select From List By Value    ${SORT_DROPDOWN}    ${value}

Get Product Prices
    [Documentation]    Returns the visible product prices as numbers, in page order.
    @{elements}=    Get WebElements    ${ITEM_PRICES}
    @{prices}=    Create List
    FOR    ${element}    IN    @{elements}
        ${text}=    Get Text    ${element}
        ${price}=    Convert To Number    ${text.replace('$', '')}
        Append To List    ${prices}    ${price}
    END
    RETURN    ${prices}

Get Product Names
    @{elements}=    Get WebElements    ${ITEM_NAMES}
    @{names}=    Create List
    FOR    ${element}    IN    @{elements}
        ${text}=    Get Text    ${element}
        Append To List    ${names}    ${text}
    END
    RETURN    ${names}

Prices Should Be Sorted
    [Arguments]    ${descending}=${FALSE}
    ${actual}=    Get Product Prices
    ${expected}=    Evaluate    sorted($actual, reverse=$descending)
    Lists Should Be Equal    ${actual}    ${expected}    msg=Prices are not sorted correctly

Names Should Be Sorted
    [Arguments]    ${descending}=${FALSE}
    ${actual}=    Get Product Names
    ${expected}=    Evaluate    sorted($actual, reverse=$descending)
    Lists Should Be Equal    ${actual}    ${expected}    msg=Names are not sorted correctly
