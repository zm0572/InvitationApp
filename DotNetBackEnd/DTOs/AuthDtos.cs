namespace InvitationApp.API.DTOs;

public record RequestOtpDto(string Phone);
public record VerifyOtpDto(string Phone, string Otp);
public record UpdateNameDto(string Name);
public record UpdateCurrencyDto(string Currency);

public record UserResponseDto(
    string UserId,
    string Name,
    string Email,
    string? Phone,
    bool IsVerified,
    string PreferredCurrency,
    DateTime CreatedAt
);

public record AuthResponseDto(
    string AccessToken,
    string RefreshToken,
    string TokenType,
    UserResponseDto User
);
