# REQ-12  Reserve a room

The system shall let a guest reserve a room only after the guest enters valid details.

| AC | Given | When | Then |
|----|-------|------|------|
| AC1 | the booking form is open | the guest taps Reserve with every field empty | errors appear for name, phone, check-in date, and policy |
| AC2 | a phone number with fewer than 10 digits | the guest taps Reserve | the message "Use 10 or 11 digits, numbers only" appears |
| AC3 | a name with fewer than 3 characters | the guest taps Reserve | the message "Name must have at least 3 characters" appears |
| AC4 | valid name, phone, check-in date, and accepted policy | the guest taps Reserve | the Choose Your Room screen opens |
| AC5 | an error under the name field | the guest types a valid name | the error disappears |

Traceability: each AC has one widget test in `test/booking_form_test.dart`, named `AC1:` to `AC5:`.