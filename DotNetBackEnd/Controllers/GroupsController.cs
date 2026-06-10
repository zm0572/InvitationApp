using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using InvitationApp.API.Data;
using InvitationApp.API.DTOs;
using InvitationApp.API.Models;

namespace InvitationApp.API.Controllers;

[ApiController, Route("api/v1/groups"), Authorize]
public class GroupsController(AppDbContext db) : ControllerBase
{
    private string UserId => User.FindFirst("user_id")!.Value;

    [HttpPost]
    public async Task<IActionResult> Create([FromBody] CreateGroupDto dto)
    {
        var group = new InviteeGroup { OwnerId = UserId, Name = dto.Name, Description = dto.Description };
        db.InviteeGroups.Add(group);
        await db.SaveChangesAsync();
        foreach (var m in dto.Members ?? [])
        {
            db.GroupMembers.Add(new GroupMember { GroupId = group.GroupId, Name = m.Name, Phone = m.Phone, Gender = m.Gender ?? "all" });
        }
        await db.SaveChangesAsync();
        return StatusCode(201, await GetGroupDto(group.GroupId));
    }

    [HttpGet]
    public async Task<IActionResult> List()
    {
        var groups = await db.InviteeGroups.Where(g => g.OwnerId == UserId).ToListAsync();
        var result = new List<GroupResponseDto>();
        foreach (var g in groups) result.Add(await GetGroupDto(g.GroupId));
        return Ok(result);
    }

    [HttpGet("{groupId}")]
    public async Task<IActionResult> Get(string groupId)
    {
        var group = await db.InviteeGroups.FirstOrDefaultAsync(g => g.GroupId == groupId && g.OwnerId == UserId);
        if (group == null) return NotFound();
        return Ok(await GetGroupDto(groupId));
    }

    [HttpPut("{groupId}")]
    public async Task<IActionResult> Update(string groupId, [FromBody] UpdateGroupDto dto)
    {
        var group = await db.InviteeGroups.FirstOrDefaultAsync(g => g.GroupId == groupId && g.OwnerId == UserId);
        if (group == null) return NotFound();
        if (dto.Name != null) group.Name = dto.Name;
        if (dto.Description != null) group.Description = dto.Description;
        group.UpdatedAt = DateTime.UtcNow;
        await db.SaveChangesAsync();
        return Ok(await GetGroupDto(groupId));
    }

    [HttpDelete("{groupId}")]
    public async Task<IActionResult> Delete(string groupId)
    {
        var group = await db.InviteeGroups.FirstOrDefaultAsync(g => g.GroupId == groupId && g.OwnerId == UserId);
        if (group == null) return NotFound();
        db.InviteeGroups.Remove(group);
        await db.SaveChangesAsync();
        return NoContent();
    }

    [HttpPost("{groupId}/members")]
    public async Task<IActionResult> AddMember(string groupId, [FromBody] CreateMemberDto dto)
    {
        var group = await db.InviteeGroups.FirstOrDefaultAsync(g => g.GroupId == groupId && g.OwnerId == UserId);
        if (group == null) return NotFound();
        var member = new GroupMember { GroupId = groupId, Name = dto.Name, Phone = dto.Phone, Gender = dto.Gender ?? "all" };
        db.GroupMembers.Add(member);
        await db.SaveChangesAsync();
        return StatusCode(201, new GroupMemberResponseDto(member.MemberId, member.GroupId, member.Name, member.Phone, member.Gender, member.CreatedAt));
    }

    [HttpDelete("{groupId}/members/{memberId}")]
    public async Task<IActionResult> RemoveMember(string groupId, string memberId)
    {
        var member = await db.GroupMembers.FirstOrDefaultAsync(m => m.MemberId == memberId && m.GroupId == groupId);
        if (member == null) return NotFound();
        db.GroupMembers.Remove(member);
        await db.SaveChangesAsync();
        return NoContent();
    }

    private async Task<GroupResponseDto> GetGroupDto(string groupId)
    {
        var group = await db.InviteeGroups.FindAsync(groupId);
        var members = await db.GroupMembers.Where(m => m.GroupId == groupId).ToListAsync();
        return new GroupResponseDto(
            group!.GroupId, group.OwnerId, group.Name, group.Description,
            group.CreatedAt, group.UpdatedAt,
            members.Select(m => new GroupMemberResponseDto(m.MemberId, m.GroupId, m.Name, m.Phone, m.Gender, m.CreatedAt)).ToList()
        );
    }
}
