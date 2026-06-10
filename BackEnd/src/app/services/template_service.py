from sqlalchemy.orm import Session
from app.models.template import Template
from app.schemas.template import TemplateCreate, TemplateUpdate


class TemplateService:
    @staticmethod
    def get_templates(db: Session, skip: int = 0, limit: int = 10, is_premium: bool = None) -> list:
        """Get templates with optional filtering"""
        query = db.query(Template)
        
        if is_premium is not None:
            query = query.filter(Template.is_premium == is_premium)
        
        return query.offset(skip).limit(limit).all()

    @staticmethod
    def get_template(db: Session, template_id: str) -> Template:
        """Get template by ID"""
        return db.query(Template).filter(Template.template_id == template_id).first()

    @staticmethod
    def create_custom_template(db: Session, template_data: TemplateCreate, user_id: str) -> Template:
        """Create a custom template"""
        # Validate content is valid JSON
        if not isinstance(template_data.content, dict):
            raise ValueError("Template content must be a valid JSON object")
        
        template = Template(
            name=template_data.name,
            description=template_data.description,
            content=str(template_data.content),
            is_premium=template_data.is_premium,
            created_by=user_id
        )
        template.set_content(template_data.content)
        
        db.add(template)
        db.commit()
        db.refresh(template)
        return template

    @staticmethod
    def get_user_purchased_templates(db: Session, user_id: str) -> list:
        """Get templates created/purchased by user"""
        return db.query(Template).filter(Template.created_by == user_id).all()

    @staticmethod
    def update_template(db: Session, template_id: str, user_id: str, template_data: TemplateUpdate) -> Template:
        """Update a template (creator only)"""
        template = db.query(Template).filter(Template.template_id == template_id).first()
        
        if not template:
            raise ValueError("Template not found")
        
        if template.created_by != user_id:
            raise ValueError("Only template creator can update")
        
        if template_data.name is not None:
            template.name = template_data.name
        
        if template_data.description is not None:
            template.description = template_data.description
        
        if template_data.content is not None:
            if not isinstance(template_data.content, dict):
                raise ValueError("Template content must be a valid JSON object")
            template.set_content(template_data.content)
        
        db.commit()
        db.refresh(template)
        return template

    @staticmethod
    def delete_template(db: Session, template_id: str, user_id: str) -> bool:
        """Delete a template (creator only)"""
        template = db.query(Template).filter(Template.template_id == template_id).first()
        
        if not template:
            raise ValueError("Template not found")
        
        if template.created_by != user_id:
            raise ValueError("Only template creator can delete")
        
        db.delete(template)
        db.commit()
        return True
