namespace InvitationApp.API.DTOs;

public record CreateGroupDto(string Name, string? Description, List<CreateMemberDto>? Members);
public record UpdateGroupDto(string? Name, string? Description);
public record CreateMemberDto(string Name, string Phone, string? Gender);

public record GroupMemberResponseDto(string MemberId, string GroupId, string Name, string Phone, string Gender, DateTime CreatedAt);
public record GroupResponseDto(string GroupId, string OwnerId, string Name, string? Description, DateTime CreatedAt, DateTime UpdatedAt, List<GroupMemberResponseDto> Members);
