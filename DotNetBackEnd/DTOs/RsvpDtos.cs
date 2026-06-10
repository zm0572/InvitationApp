namespace InvitationApp.API.DTOs;

public record SubmitRsvpDto(
    string InvitationId,
    string Response,
    int GuestCount,
    string? DietaryRestrictions,
    string? SpecialRequests
);

public record RsvpResponseDto(
    string RsvpId,
    string InvitationId,
    string Response,
    int GuestCount,
    string? DietaryRestrictions,
    string? SpecialRequests,
    DateTime RespondedAt
);

public record RsvpSummaryDto(
    int TotalAttending,
    int TotalNotAttending,
    int TotalMaybe,
    int TotalPending,
    int TotalGuests
);
