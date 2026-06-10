from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from app.db.session import get_db
from app.core.dependencies import get_current_user
from app.models.group import InviteeGroup, GroupMember
from app.schemas.group import GroupCreate, GroupUpdate, GroupResponse, GroupMemberCreate, GroupMemberResponse
from typing import List

router = APIRouter(prefix="/groups", tags=["groups"])


@router.post("", response_model=GroupResponse, status_code=status.HTTP_201_CREATED)
def create_group(data: GroupCreate, current_user: str = Depends(get_current_user), db: Session = Depends(get_db)):
    group = InviteeGroup(owner_id=current_user, name=data.name, description=data.description)
    db.add(group)
    db.flush()
    for m in (data.members or []):
        db.add(GroupMember(group_id=group.group_id, name=m.name, phone=m.phone, gender=m.gender or "all"))
    db.commit()
    db.refresh(group)
    return GroupResponse.model_validate(group)


@router.get("", response_model=List[GroupResponse])
def list_groups(current_user: str = Depends(get_current_user), db: Session = Depends(get_db)):
    groups = db.query(InviteeGroup).filter(InviteeGroup.owner_id == current_user).all()
    return [GroupResponse.model_validate(g) for g in groups]


@router.get("/{group_id}", response_model=GroupResponse)
def get_group(group_id: str, current_user: str = Depends(get_current_user), db: Session = Depends(get_db)):
    group = db.query(InviteeGroup).filter(InviteeGroup.group_id == group_id, InviteeGroup.owner_id == current_user).first()
    if not group:
        raise HTTPException(status_code=404, detail="Group not found")
    return GroupResponse.model_validate(group)


@router.put("/{group_id}", response_model=GroupResponse)
def update_group(group_id: str, data: GroupUpdate, current_user: str = Depends(get_current_user), db: Session = Depends(get_db)):
    group = db.query(InviteeGroup).filter(InviteeGroup.group_id == group_id, InviteeGroup.owner_id == current_user).first()
    if not group:
        raise HTTPException(status_code=404, detail="Group not found")
    if data.name is not None:
        group.name = data.name
    if data.description is not None:
        group.description = data.description
    db.commit()
    db.refresh(group)
    return GroupResponse.model_validate(group)


@router.delete("/{group_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_group(group_id: str, current_user: str = Depends(get_current_user), db: Session = Depends(get_db)):
    group = db.query(InviteeGroup).filter(InviteeGroup.group_id == group_id, InviteeGroup.owner_id == current_user).first()
    if not group:
        raise HTTPException(status_code=404, detail="Group not found")
    db.delete(group)
    db.commit()


@router.post("/{group_id}/members", response_model=GroupMemberResponse, status_code=status.HTTP_201_CREATED)
def add_member(group_id: str, data: GroupMemberCreate, current_user: str = Depends(get_current_user), db: Session = Depends(get_db)):
    group = db.query(InviteeGroup).filter(InviteeGroup.group_id == group_id, InviteeGroup.owner_id == current_user).first()
    if not group:
        raise HTTPException(status_code=404, detail="Group not found")
    member = GroupMember(group_id=group_id, name=data.name, phone=data.phone, gender=data.gender or "all")
    db.add(member)
    db.commit()
    db.refresh(member)
    return GroupMemberResponse.model_validate(member)


@router.delete("/{group_id}/members/{member_id}", status_code=status.HTTP_204_NO_CONTENT)
def remove_member(group_id: str, member_id: str, current_user: str = Depends(get_current_user), db: Session = Depends(get_db)):
    member = db.query(GroupMember).filter(GroupMember.member_id == member_id, GroupMember.group_id == group_id).first()
    if not member:
        raise HTTPException(status_code=404, detail="Member not found")
    db.delete(member)
    db.commit()
