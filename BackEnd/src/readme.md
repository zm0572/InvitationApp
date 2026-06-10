venv

venv/Scripts/activate

pip install -r requirements.txt

uvicorn app.main:app --reload

#####this line is for to run the app on specific port only
uvicorn app.main:app --host 0.0.0.0 --port 8085 --reload

```bash
## NOT IN USE RIGHT NOW
docker run -d --name=supertokens-appraisal-system -p 3567:3567 -e ACCESS_TOKEN_VALIDITY=2592000 -e REFRESH_TOKEN_VALIDITY=50000 -e  POSTGRESQL_CONNECTION_URI="postgresql://postgres:lms%401234@125.99.189.203:5432/LMS?currentSchema=pedp" registry.supertokens.io/supertokens/supertokens-postgresql
```
Create .env file and take reference from .env.dummy
