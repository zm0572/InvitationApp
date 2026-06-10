namespace InvitationApp.API.DTOs;

public record CreateEventDto(
    string Title,
    string? Description,
    string? Location,
    DateTime? EventDate,
    string? EventType,
    string? CardId,
    string? ParentEventId
);

public record UpdateEventDto(
    string? Title,
    string? Description,
    string? Location,
    DateTime? EventDate,
    string? Status,
    string? CardId
);

public record EventResponseDto(
    string EventId,
    string HostId,
    string? ParentEventId,
    string Title,
    string? Description,
    string? Location,
    DateTime? EventDate,
    string? EventType,
    string Status,
    string? CardId,
    DateTime CreatedAt,
    DateTime UpdatedAt
);
