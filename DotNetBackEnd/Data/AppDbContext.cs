using Microsoft.EntityFrameworkCore;
using InvitationApp.API.Models;

namespace InvitationApp.API.Data;

public class AppDbContext(DbContextOptions<AppDbContext> options) : DbContext(options)
{
    public DbSet<User> Users => Set<User>();
    public DbSet<OTP> OTPs => Set<OTP>();
    public DbSet<Event> Events => Set<Event>();
    public DbSet<Invitation> Invitations => Set<Invitation>();
    public DbSet<RSVP> RSVPs => Set<RSVP>();
    public DbSet<Reminder> Reminders => Set<Reminder>();
    public DbSet<InvitationCard> InvitationCards => Set<InvitationCard>();
    public DbSet<InviteeGroup> InviteeGroups => Set<InviteeGroup>();
    public DbSet<GroupMember> GroupMembers => Set<GroupMember>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        // Event self-referencing
        modelBuilder.Entity<Event>()
            .HasOne(e => e.ParentEvent)
            .WithMany(e => e.SubEvents)
            .HasForeignKey(e => e.ParentEventId)
            .OnDelete(DeleteBehavior.Cascade);

        // RSVP unique per invitation
        modelBuilder.Entity<RSVP>()
            .HasIndex(r => r.InvitationId)
            .IsUnique();

        // Indexes
        modelBuilder.Entity<User>().HasIndex(u => u.Email);
        modelBuilder.Entity<User>().HasIndex(u => u.Phone);
        modelBuilder.Entity<OTP>().HasIndex(o => o.Phone);
        modelBuilder.Entity<OTP>().HasIndex(o => o.ExpiresAt);
        modelBuilder.Entity<Event>().HasIndex(e => e.HostId);
        modelBuilder.Entity<Event>().HasIndex(e => e.ParentEventId);
        modelBuilder.Entity<Invitation>().HasIndex(i => i.EventId);
        modelBuilder.Entity<Invitation>().HasIndex(i => i.SenderId);
        modelBuilder.Entity<InviteeGroup>().HasIndex(g => g.OwnerId);
        modelBuilder.Entity<GroupMember>().HasIndex(m => m.GroupId);
    }
}
