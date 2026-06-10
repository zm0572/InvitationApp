"""Seed invitation cards (free and premium templates)"""
from sqlalchemy.orm import Session
from app.models.invitation_card import InvitationCard
import json


def seed_invitation_cards(db: Session):
    """Create sample invitation cards"""
    
    # Check if cards already exist
    existing = db.query(InvitationCard).first()
    if existing:
        print("Invitation cards already seeded")
        return
    
    cards = [
        # FREE CARDS
        {
            "name": "Classic Elegance",
            "description": "Simple and elegant design perfect for any occasion",
            "category": "general",
            "is_premium": False,
            "price": 0,
            "background_color": "#FFFFFF",
            "text_color": "#333333",
            "font_family": "Arial",
            "template_structure": json.dumps({
                "layout": "centered",
                "sections": ["header", "details", "rsvp"]
            })
        },
        {
            "name": "Birthday Bash",
            "description": "Fun and colorful birthday invitation",
            "category": "birthday",
            "is_premium": False,
            "price": 0,
            "background_color": "#FFE5B4",
            "text_color": "#FF6B6B",
            "font_family": "Comic Sans MS",
            "template_structure": json.dumps({
                "layout": "playful",
                "sections": ["header", "details", "rsvp"],
                "decorations": ["balloons", "confetti"]
            })
        },
        {
            "name": "Corporate Professional",
            "description": "Professional design for business events",
            "category": "corporate",
            "is_premium": False,
            "price": 0,
            "background_color": "#F5F5F5",
            "text_color": "#2C3E50",
            "font_family": "Helvetica",
            "template_structure": json.dumps({
                "layout": "formal",
                "sections": ["header", "agenda", "details", "rsvp"]
            })
        },
        
        # PREMIUM CARDS
        {
            "name": "Golden Wedding",
            "description": "Luxurious gold-themed wedding invitation with elegant borders",
            "category": "wedding",
            "is_premium": True,
            "price": 499,  # $4.99
            "background_color": "#FFF8DC",
            "text_color": "#8B7355",
            "font_family": "Georgia",
            "template_structure": json.dumps({
                "layout": "luxury",
                "sections": ["header", "couple_names", "details", "rsvp", "registry"],
                "decorations": ["gold_border", "floral_pattern"],
                "animations": ["fade_in", "sparkle"]
            })
        },
        {
            "name": "Royal Celebration",
            "description": "Premium design with royal blue and gold accents",
            "category": "wedding",
            "is_premium": True,
            "price": 599,  # $5.99
            "background_color": "#000080",
            "text_color": "#FFD700",
            "font_family": "Palatino",
            "template_structure": json.dumps({
                "layout": "royal",
                "sections": ["header", "couple_names", "details", "rsvp", "directions"],
                "decorations": ["crown", "gold_trim", "royal_crest"],
                "animations": ["slide_in", "golden_glow"]
            })
        },
        {
            "name": "Modern Minimalist",
            "description": "Sleek and modern design with clean lines",
            "category": "general",
            "is_premium": True,
            "price": 299,  # $2.99
            "background_color": "#FAFAFA",
            "text_color": "#212121",
            "font_family": "Roboto",
            "template_structure": json.dumps({
                "layout": "minimalist",
                "sections": ["header", "details", "rsvp"],
                "decorations": ["geometric_shapes"],
                "animations": ["smooth_fade"]
            })
        },
        {
            "name": "Floral Paradise",
            "description": "Beautiful floral design perfect for garden parties",
            "category": "birthday",
            "is_premium": True,
            "price": 399,  # $3.99
            "background_color": "#FFF0F5",
            "text_color": "#8B4789",
            "font_family": "Brush Script MT",
            "template_structure": json.dumps({
                "layout": "garden",
                "sections": ["header", "details", "rsvp", "dress_code"],
                "decorations": ["flowers", "butterflies", "vines"],
                "animations": ["petal_fall", "bloom"]
            })
        },
        {
            "name": "Tech Conference",
            "description": "Modern tech-themed design for conferences and seminars",
            "category": "corporate",
            "is_premium": True,
            "price": 349,  # $3.49
            "background_color": "#1E1E1E",
            "text_color": "#00D9FF",
            "font_family": "Courier New",
            "template_structure": json.dumps({
                "layout": "tech",
                "sections": ["header", "speakers", "agenda", "details", "rsvp"],
                "decorations": ["circuit_pattern", "tech_icons"],
                "animations": ["digital_glitch", "neon_glow"]
            })
        },
    ]
    
    for card_data in cards:
        card = InvitationCard(**card_data)
        db.add(card)
    
    db.commit()
    print(f"✅ Seeded {len(cards)} invitation cards")


if __name__ == "__main__":
    from app.db.session import SessionLocal
    db = SessionLocal()
    try:
        seed_invitation_cards(db)
    finally:
        db.close()
