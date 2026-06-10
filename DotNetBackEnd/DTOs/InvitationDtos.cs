namespace InvitationApp.API.DTOs;

public record CreateInvitationDto(
    string EventId,
    string? RecipientName,
    string? RecipientEmail,
    string? RecipientPhone,
    string? AudienceType,
    int? GuestCount,
    string? CardId,
    string? TemplateId
);

public record UpdateStatusDto(string Status);

public record InvitationResponseDto(
    string InvitationId,
    string EventId,
    string SenderId,
    string? RecipientName,
    string? RecipientEmail,
    string? RecipientPhone,
    string AudienceType,
    int GuestCount,
    string? CardId,
    string Status,
    int BilledAmount,
    string BilledCurrency,
    bool IsBilled,
    DateTime? SentAt,
    DateTime? OpenedAt,
    DateTime CreatedAt,
    DateTime UpdatedAt
);
