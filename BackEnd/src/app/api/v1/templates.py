from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from app.db.session import get_db
from app.core.dependencies import get_current_user
from app.services.template_service import TemplateService
from app.schemas.template import TemplateCreate, TemplateUpdate, TemplateResponse

router = APIRouter(prefix="/templates", tags=["templates"])


@router.get("", response_model=list[TemplateResponse])
def list_templates(
    skip: int = 0,
    limit: int = 10,
    is_premium: bool = None,
    db: Session = Depends(get_db)
):
    """List templates"""
    templates = TemplateService.get_templates(db, skip, limit, is_premium)
    return [TemplateResponse.from_orm(t) for t in templates]


@router.get("/{template_id}", response_model=TemplateResponse)
def get_template(
    template_id: str,
    db: Session = Depends(get_db)
):
    """Get template by ID"""
    template = TemplateService.get_template(db, template_id)
    if not template:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Template not found")
    return TemplateResponse.from_orm(template)


@router.post("", response_model=TemplateResponse, status_code=status.HTTP_201_CREATED)
def create_template(
    template_data: TemplateCreate,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Create a custom template"""
    try:
        template = TemplateService.create_custom_template(db, template_data, current_user)
        return TemplateResponse.from_orm(template)
    except ValueError as e:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(e))


@router.get("/user/purchased", response_model=list[TemplateResponse])
def get_user_templates(
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Get templates created by user"""
    templates = TemplateService.get_user_purchased_templates(db, current_user)
    return [TemplateResponse.from_orm(t) for t in templates]


@router.put("/{template_id}", response_model=TemplateResponse)
def update_template(
    template_id: str,
    template_data: TemplateUpdate,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Update a template"""
    try:
        template = TemplateService.update_template(db, template_id, current_user, template_data)
        return TemplateResponse.from_orm(template)
    except ValueError as e:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(e))


@router.delete("/{template_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_template(
    template_id: str,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Delete a template"""
    try:
        TemplateService.delete_template(db, template_id, current_user)
    except ValueError as e:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(e))
