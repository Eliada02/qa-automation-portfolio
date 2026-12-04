# User story: Checkout information

As a logged-in customer with at least one product in the cart,
I want to enter my name and postal code during checkout,
so that my order can be prepared for delivery.

Acceptance criteria:

AC1: The "Your Information" page has three required fields: First Name, Last Name and Zip/Postal Code.
AC2: When a required field is empty and the user clicks Continue, an error message names the first missing field and the user stays on the page.
AC3: When all fields are filled and the user clicks Continue, the Checkout Overview page opens.
AC4: The Cancel button returns the user to the cart without losing the cart contents.
AC5: The error message can be closed with the X button, and the fields keep the values already typed.
