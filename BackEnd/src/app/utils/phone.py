import phonenumbers
from phonenumbers.phonenumberutil import NumberParseException


def format_phone_number(phone: str) -> str:
    try:
        parsed_number = phonenumbers.parse(phone, None)
        if not phonenumbers.is_valid_number(parsed_number):
            raise ValueError("Invalid phone number")
        return phonenumbers.format_number(
            parsed_number, phonenumbers.PhoneNumberFormat.E164
        )
    except NumberParseException:
        raise ValueError("Invalid phone number format")
