*** Settings ***
Documentation       API client keywords for Restful-Booker (https://restful-booker.herokuapp.com).
Library             RequestsLibrary
Library             Collections


*** Variables ***
${API_URL}          https://restful-booker.herokuapp.com
${API_USER}         admin
${API_PASS}         password123
${SESSION}          booker


*** Keywords ***
Create Booker Session
    &{headers}=    Create Dictionary    Content-Type=application/json    Accept=application/json
    Create Session    ${SESSION}    ${API_URL}    headers=${headers}    verify=${TRUE}

Get Auth Token
    &{body}=    Create Dictionary    username=${API_USER}    password=${API_PASS}
    ${response}=    POST On Session    ${SESSION}    /auth    json=${body}    expected_status=200
    Dictionary Should Contain Key    ${response.json()}    token
    RETURN    ${response.json()}[token]

Auth Headers
    [Arguments]    ${token}
    &{headers}=    Create Dictionary    Cookie=token=${token}
    RETURN    ${headers}

Build Booking Payload
    [Arguments]    ${firstname}=Test    ${lastname}=QA    ${totalprice}=150
    ...    ${depositpaid}=${TRUE}    ${checkin}=2027-01-10    ${checkout}=2027-01-15
    ...    ${additionalneeds}=Breakfast
    ${totalprice}=    Convert To Integer    ${totalprice}
    &{dates}=    Create Dictionary    checkin=${checkin}    checkout=${checkout}
    &{booking}=    Create Dictionary
    ...    firstname=${firstname}
    ...    lastname=${lastname}
    ...    totalprice=${totalprice}
    ...    depositpaid=${depositpaid}
    ...    bookingdates=${dates}
    ...    additionalneeds=${additionalneeds}
    RETURN    ${booking}

Create Booking
    [Documentation]    Creates a booking and returns its id.
    [Arguments]    ${payload}
    ${response}=    POST On Session    ${SESSION}    /booking    json=${payload}    expected_status=200
    Dictionary Should Contain Key    ${response.json()}    bookingid
    RETURN    ${response.json()}[bookingid]

Get Booking
    [Arguments]    ${booking_id}    ${expected_status}=200
    ${response}=    GET On Session    ${SESSION}    /booking/${booking_id}    expected_status=${expected_status}
    RETURN    ${response}

Booking Should Match Payload
    [Arguments]    ${actual}    ${expected}
    Should Be Equal    ${actual}[firstname]    ${expected}[firstname]
    Should Be Equal    ${actual}[lastname]    ${expected}[lastname]
    Should Be Equal As Integers    ${actual}[totalprice]    ${expected}[totalprice]
    Should Be Equal    ${actual}[depositpaid]    ${expected}[depositpaid]
    Should Be Equal    ${actual}[bookingdates][checkin]    ${expected}[bookingdates][checkin]
    Should Be Equal    ${actual}[bookingdates][checkout]    ${expected}[bookingdates][checkout]
    Should Be Equal    ${actual}[additionalneeds]    ${expected}[additionalneeds]
