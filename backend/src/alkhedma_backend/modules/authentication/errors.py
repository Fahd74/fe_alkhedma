"""Authentication module persistence conflicts."""


class AccountAlreadyExists(Exception):
    """The Firebase identity is already bound to an incompatible app account."""
