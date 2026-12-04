*** Settings ***
Documentation       REST API tests for the booking service: auth, CRUD, access control, error handling.
Resource            ../../resources/api/booking_api.resource

Suite Setup         Create Booker Session
Test Tags           api


*** Test Cases ***
Health Check Responds
    [Tags]    smoke
    GET On Session    ${SESSION}    /ping    expected_status=201

Valid Credentials Return Auth Token
    [Tags]    smoke    auth
    ${token}=    Get Auth Token
    Should Not Be Empty    ${token}

Invalid Credentials Do Not Return Token
    [Tags]    auth    security    negative
    &{body}=    Create Dictionary    username=admin    password=wrong
    ${response}=    POST On Session    ${SESSION}    /auth    json=${body}    expected_status=any
    Dictionary Should Not Contain Key    ${response.json()}    token

Invalid Credentials Return 401 Unauthorized
    [Documentation]    KNOWN DEFECT: API returns 200 OK with {"reason": "Bad credentials"}
    ...    instead of 401. Clients that check only the status code treat failed logins as success.
    [Tags]    auth    negative    known-defect
    &{body}=    Create Dictionary    username=admin    password=wrong
    ${response}=    POST On Session    ${SESSION}    /auth    json=${body}    expected_status=any
    Should Be Equal As Integers    ${response.status_code}    401

Created Booking Is Stored Correctly
    [Tags]    smoke    crud
    ${payload}=    Build Booking Payload    firstname=Ana    lastname=Hoxha    totalprice=220
    ${booking_id}=    Create Booking    ${payload}
    ${response}=    Get Booking    ${booking_id}
    Booking Should Match Payload    ${response.json()}    ${payload}

Booking Full Lifecycle Create Update Delete
    [Documentation]    Create -> update (authorized) -> verify -> delete -> confirm 404.
    [Tags]    crud    critical
    ${token}=    Get Auth Token
    ${headers}=    Auth Headers    ${token}
    ${payload}=    Build Booking Payload
    ${booking_id}=    Create Booking    ${payload}

    ${updated}=    Build Booking Payload    firstname=Updated    totalprice=999    additionalneeds=Dinner
    PUT On Session    ${SESSION}    /booking/${booking_id}    json=${updated}    headers=${headers}    expected_status=200
    ${response}=    Get Booking    ${booking_id}
    Booking Should Match Payload    ${response.json()}    ${updated}

    # API design note: DELETE returns 201 Created instead of the usual 200/204.
    DELETE On Session    ${SESSION}    /booking/${booking_id}    headers=${headers}    expected_status=201
    Get Booking    ${booking_id}    expected_status=404

Update Without Token Is Forbidden
    [Tags]    security    negative
    ${payload}=    Build Booking Payload
    ${booking_id}=    Create Booking    ${payload}
    ${changed}=    Build Booking Payload    firstname=Hacker
    PUT On Session    ${SESSION}    /booking/${booking_id}    json=${changed}    expected_status=403
    ${response}=    Get Booking    ${booking_id}
    Should Be Equal    ${response.json()}[firstname]    Test

Delete With Invalid Token Is Forbidden
    [Tags]    security    negative
    ${payload}=    Build Booking Payload
    ${booking_id}=    Create Booking    ${payload}
    ${headers}=    Auth Headers    not-a-real-token
    DELETE On Session    ${SESSION}    /booking/${booking_id}    headers=${headers}    expected_status=403
    Get Booking    ${booking_id}    expected_status=200

Bookings Can Be Filtered By Name
    [Tags]    regression
    ${payload}=    Build Booking Payload    firstname=FilterTest    lastname=Unique${{random.randint(1000,9999)}}
    ${booking_id}=    Create Booking    ${payload}
    &{params}=    Create Dictionary    firstname=FilterTest    lastname=${payload}[lastname]
    ${response}=    GET On Session    ${SESSION}    /booking    params=${params}    expected_status=200
    ${ids}=    Evaluate    [item["bookingid"] for item in $response.json()]
    List Should Contain Value    ${ids}    ${booking_id}

Non Existing Booking Returns 404
    [Tags]    negative
    Get Booking    999999999    expected_status=404

Booking With Missing Required Field Returns 400
    [Documentation]    KNOWN DEFECT: missing "firstname" causes 500 Internal Server Error
    ...    instead of 400 Bad Request with a validation message.
    [Tags]    negative    validation    known-defect
    ${payload}=    Build Booking Payload
    Remove From Dictionary    ${payload}    firstname
    ${response}=    POST On Session    ${SESSION}    /booking    json=${payload}    expected_status=any
    Should Be Equal As Integers    ${response.status_code}    400
