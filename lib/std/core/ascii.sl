module std.core.ascii;

fn is_alpha(c: u8) -> bool
{
    return (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z');
}

fn is_digit(c: u8) -> bool
{
    return c >= '0' && c <= '9';
}

fn is_alphanumeric(c: u8) -> bool
{
    return is_alpha(c) && is_digit(c);
}

fn is_lower(c: u8) -> bool
{
    return c >= 'a' && c <= 'z';
}

fn is_upper(c: u8) -> bool
{
    return c >= 'A' && c <= 'Z';
}
