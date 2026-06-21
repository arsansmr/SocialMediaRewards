import re
from typing import List, Optional

from fastapi import FastAPI, HTTPException, Body, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel

import config
import storage
from config import LANGUAGE_NAMES, PLATFORM_LABELS, PLATFORMS

app = FastAPI(
    title="SocialMediaRewards Mobile API",
    description="API backend for the SocialMediaRewards mobile client.",
    version="1.0.0",
)


def _api_key_from_request(request: Request) -> Optional[str]:
    return request.headers.get(config.API_KEY_HEADER)


@app.middleware("http")
async def require_api_key(request: Request, call_next):
    if request.url.path.startswith("/api/v1") and config.API_KEY:
        api_key = _api_key_from_request(request)
        if api_key != config.API_KEY:
            return JSONResponse(status_code=401, content={"detail": "Unauthorized"})
    return await call_next(request)


class RewardItem(BaseModel):
    id: str
    title: str
    description: str
    cost: int
    redeemed: bool


class ReferralOffer(BaseModel):
    id: str
    title: str
    description: str
    reward_points: int


REWARD_OFFERS = [
    RewardItem(
        id="paypal",
        title="PayPal",
        description="Redeem 5,000 points for instant PayPal cash.",
        cost=5000,
        redeemed=False,
    ),
    RewardItem(
        id="amazon",
        title="Amazon Gift Card",
        description="Redeem 3,000 points for an Amazon gift card.",
        cost=3000,
        redeemed=False,
    ),
    RewardItem(
        id="google_play",
        title="Google Play",
        description="Redeem 2,000 points for Google Play credit.",
        cost=2000,
        redeemed=False,
    ),
    RewardItem(
        id="itunes",
        title="iTunes / App Store",
        description="Redeem 2,000 points for iTunes or App Store credit.",
        cost=2000,
        redeemed=False,
    ),
    RewardItem(
        id="spotify",
        title="Spotify",
        description="Redeem 1,500 points for Spotify credit.",
        cost=1500,
        redeemed=False,
    ),
    RewardItem(
        id="netflix",
        title="Netflix",
        description="Redeem 2,500 points for Netflix credit.",
        cost=2500,
        redeemed=False,
    ),
    RewardItem(
        id="mobile_topup",
        title="Mobile Top-up",
        description="Convert points into mobile credit for supported operators.",
        cost=500,
        redeemed=False,
    ),
    RewardItem(
        id="premium_voucher",
        title="Premium Voucher",
        description="Redeem 4,000 points for an exclusive premium voucher.",
        cost=4000,
        redeemed=False,
    ),
]

REFERRAL_OFFERS = [
    ReferralOffer(
        id="ref-1",
        title="Invite friends",
        description="Share your code and earn bonus points for each accepted invite.",
        reward_points=120,
    ),
    ReferralOffer(
        id="ref-2",
        title="Group challenge",
        description="Reach 10 active referrals and unlock special campaign rewards.",
        reward_points=240,
    ),
]

TOPUP_OPERATORS_BY_COUNTRY = {
    "IR": ["همراه اول", "ایرانسل", "رایتل"],
    "PK": ["Jazz", "Telenor", "Zong", "Ufone"],
    "AF": ["Etisalat", "Roshan", "Atoma", "Salaam", "Afghan Wireless"],
    "AE": ["Etisalat", "du"],
    "SA": ["STC", "Mobily", "Zain"],
    "TR": ["Turkcell", "Vodafone TR", "Turk Telekom"],
    "US": ["AT&T", "Verizon", "T-Mobile"],
}

TOPUP_COUNTRY_DIAL_CODES = {
    "IR": "+98",
    "PK": "+92",
    "AF": "+93",
    "AE": "+971",
    "SA": "+966",
    "TR": "+90",
    "US": "+1",
}

TASK_REWARD_POINTS = 10


class RewardRedemptionRequest(BaseModel):
    reward_id: str


class RewardRedemptionResponse(BaseModel):
    user_id: int
    reward_id: str
    balance: int
    redeemed: bool


class MobileTopupRequest(BaseModel):
    amount: int
    phone_number: str
    country: str
    operator: str


class MobileTopupResponse(BaseModel):
    user_id: int
    balance: int
    amount: int
    phone_number: str
    country: str
    operator: str


app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


def get_platform_label(platform_key: str) -> str:
    return PLATFORM_LABELS.get(platform_key, {}).get("EN", platform_key)


class HistoryEntry(BaseModel):
    amount: int
    reason: str
    type: str
    timestamp: str
    platform: Optional[str] = None
    link: Optional[str] = None


class UserProfileResponse(BaseModel):
    user_id: int
    code: str
    balance: int
    referrals: int
    language: str
    display_name: Optional[str] = None
    referred_by: Optional[str]
    history_count: int


class TaskResponse(BaseModel):
    platform: str
    label: str
    icon: str
    active: bool
    link: Optional[str]
    opened: bool
    completed: bool


class RegisterResponse(BaseModel):
    user_id: int
    code: str


class LanguageRequest(BaseModel):
    language: str


class TaskActionRequest(BaseModel):
    platform: str


class RegisterRequest(BaseModel):
    referrer_code: Optional[str] = None
    display_name: Optional[str] = None
    language: Optional[str] = None


class UserStatsResponse(BaseModel):
    today_total: int
    weekly_total: int
    monthly_total: int
    highest_transaction: Optional[HistoryEntry] = None


@app.get("/api/v1/status")
def status() -> dict:
    return {"status": "ok", "message": "SocialMediaRewards API is running"}


@app.post("/api/v1/users/{user_id}/register", response_model=RegisterResponse)
def register_user(
    user_id: int,
    request: RegisterRequest = Body(default_factory=RegisterRequest),
    referrer_code: Optional[str] = None,
) -> RegisterResponse:
    code = storage.get_or_create_user_code(
        user_id,
        referrer_code=request.referrer_code or referrer_code,
        display_name=request.display_name,
        language=request.language,
    )
    return RegisterResponse(user_id=user_id, code=code)


@app.get("/api/v1/users/{user_id}/profile", response_model=UserProfileResponse)
def get_user_profile(user_id: int) -> UserProfileResponse:
    users = storage.load_user_ids()
    user = users.get(str(user_id))
    if not user:
        raise HTTPException(status_code=404, detail="User not found")

    return UserProfileResponse(
        user_id=user_id,
        code=user.get("code", ""),
        balance=user.get("balance", 0),
        referrals=storage.count_referrals(user_id),
        language=user.get("language", "EN"),
        display_name=user.get("display_name", ""),
        referred_by=user.get("referred_by", ""),
        history_count=len(user.get("history", [])),
    )


@app.get("/api/v1/users/{user_id}/history", response_model=List[HistoryEntry])
def get_user_history(user_id: int, tx_type: Optional[str] = None) -> List[HistoryEntry]:
    users = storage.load_user_ids()
    user = users.get(str(user_id))
    if not user:
        raise HTTPException(status_code=404, detail="User not found")

    history = user.get("history", [])
    if tx_type:
        history = [item for item in history if item.get("type") == tx_type]

    return [HistoryEntry(**item) for item in history[-50:]]


@app.get("/api/v1/users/{user_id}/stats", response_model=UserStatsResponse)
def get_user_stats(user_id: int) -> UserStatsResponse:
    users = storage.load_user_ids()
    user = users.get(str(user_id))
    if not user:
        raise HTTPException(status_code=404, detail="User not found")

    today_total = storage.get_today_total(user_id)
    weekly_total = storage.calculate_period_total(user_id, 7)
    monthly_total = storage.calculate_period_total(user_id, 30)
    highest_transaction = storage.get_highest_transaction(user_id)
    return UserStatsResponse(
        today_total=today_total,
        weekly_total=weekly_total,
        monthly_total=monthly_total,
        highest_transaction=highest_transaction,
    )


@app.get("/api/v1/users/{user_id}/tasks", response_model=List[TaskResponse])
def get_user_tasks(user_id: int) -> List[TaskResponse]:
    users = storage.load_user_ids()
    if str(user_id) not in users:
        raise HTTPException(status_code=404, detail="User not found")

    status = storage.load_task_status()
    tasks: List[TaskResponse] = []
    for platform_key, icon in PLATFORMS.items():
        platform_info = status.get(platform_key, {"active": False, "link": ""})
        link = platform_info.get("link", "")
        completed = storage.has_completed_link(user_id, link)
        opened = storage.has_opened_link(user_id, link)
        tasks.append(
            TaskResponse(
                platform=platform_key,
                label=PLATFORM_LABELS.get(platform_key, {}).get("EN", platform_key),
                icon=icon,
                active=platform_info.get("active", False),
                link=link or None,
                opened=opened,
                completed=completed,
            )
        )
    return tasks


@app.get("/api/v1/platforms")
def get_platforms() -> dict:
    return {
        "platforms": [
            {
                "key": key,
                "icon": icon,
                "label": PLATFORM_LABELS.get(key, {}).get("EN", key),
            }
            for key, icon in PLATFORMS.items()
        ]
    }


@app.get("/api/v1/rewards")
def get_rewards() -> dict:
    return {"rewards": [item.dict() for item in REWARD_OFFERS]}


@app.get("/api/v1/users/{user_id}/rewards")
def get_user_rewards(user_id: int) -> dict:
    users = storage.load_user_ids()
    if str(user_id) not in users:
        raise HTTPException(status_code=404, detail="User not found")

    available = []
    for item in REWARD_OFFERS:
        redeemed = storage.has_redeemed_reward(user_id, item.id)
        available.append({**item.dict(), "redeemed": redeemed})
    return {"rewards": available}


@app.post(
    "/api/v1/users/{user_id}/rewards/redeem",
    response_model=RewardRedemptionResponse,
)
def redeem_reward(user_id: int, request: RewardRedemptionRequest) -> RewardRedemptionResponse:
    users = storage.load_user_ids()
    if str(user_id) not in users:
        raise HTTPException(status_code=404, detail="User not found")

    reward = next((item for item in REWARD_OFFERS if item.id == request.reward_id), None)
    if reward is None:
        raise HTTPException(status_code=404, detail="Reward not found")

    try:
        balance = storage.redeem_reward(
            user_id,
            reward.id,
            reward.cost,
            reason=f"Redeemed {reward.title}",
        )
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc))

    return RewardRedemptionResponse(
        user_id=user_id,
        reward_id=reward.id,
        balance=balance,
        redeemed=True,
    )


@app.post("/api/v1/users/{user_id}/mobile-topup", response_model=MobileTopupResponse)
def mobile_topup(user_id: int, request: MobileTopupRequest) -> MobileTopupResponse:
    if not storage.user_exists(user_id):
        raise HTTPException(status_code=404, detail="User not found")

    if request.amount < 100:
        raise HTTPException(status_code=400, detail="Amount must be at least 100 points")

    if request.country not in TOPUP_OPERATORS_BY_COUNTRY:
        raise HTTPException(status_code=400, detail="Invalid country for mobile top-up")

    if request.operator not in TOPUP_OPERATORS_BY_COUNTRY[request.country]:
        raise HTTPException(status_code=400, detail="Invalid operator for selected country")

    dial_code = TOPUP_COUNTRY_DIAL_CODES.get(request.country)
    if not dial_code or not request.phone_number.startswith(dial_code):
        raise HTTPException(status_code=400, detail=f"Phone number must start with {dial_code}")

    if not re.fullmatch(r"^\+\d{6,15}$", request.phone_number):
        raise HTTPException(
            status_code=400,
            detail="Phone number must contain only digits after the leading +",
        )

    try:
        new_balance = storage.convert_points_to_mobile_credit(
            user_id,
            request.amount,
            request.phone_number,
            request.country,
            request.operator,
        )
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc))

    return MobileTopupResponse(
        user_id=user_id,
        balance=new_balance,
        amount=request.amount,
        phone_number=request.phone_number,
        country=request.country,
        operator=request.operator,
    )


@app.get("/api/v1/referrals")
def get_referrals() -> dict:
    return {"referrals": [item.dict() for item in REFERRAL_OFFERS]}


@app.get("/api/v1/languages")
def get_languages() -> dict:
    return {"languages": LANGUAGE_NAMES}


@app.post("/api/v1/users/{user_id}/language")
def set_user_language(user_id: int, request: LanguageRequest) -> dict:
    language = request.language.upper()
    storage.set_user_language(user_id, language)
    return {"user_id": user_id, "language": language}


@app.post("/api/v1/users/{user_id}/tasks/open")
def open_task_link(user_id: int, request: TaskActionRequest) -> dict:
    users = storage.load_user_ids()
    if str(user_id) not in users:
        raise HTTPException(status_code=404, detail="User not found")

    platform = request.platform.upper()
    if not storage.is_valid_platform(platform):
        raise HTTPException(status_code=400, detail="Invalid platform")

    status = storage.load_task_status().get(platform, {})
    link = status.get("link", "")
    if not link:
        raise HTTPException(status_code=400, detail="No active link for this platform")

    storage.mark_link_opened(user_id, link)
    return {
        "user_id": user_id,
        "platform": platform,
        "link": link,
        "opened": True,
    }


@app.post("/api/v1/users/{user_id}/tasks/complete")
def complete_task(user_id: int, request: TaskActionRequest) -> dict:
    users = storage.load_user_ids()
    if str(user_id) not in users:
        raise HTTPException(status_code=404, detail="User not found")

    platform = request.platform.upper()
    if not storage.is_valid_platform(platform):
        raise HTTPException(status_code=400, detail="Invalid platform")

    status = storage.load_task_status().get(platform, {})
    link = status.get("link", "")
    if not status.get("active") or not link:
        raise HTTPException(status_code=400, detail="Task is not active")

    if storage.has_completed_link(user_id, link):
        return {"success": False, "message": "Task already completed"}

    balance = storage.add_user_balance(
        user_id,
        amount=TASK_REWARD_POINTS,
        reason=f"Completed {platform} task",
        tx_type="daily",
        platform=platform,
        link=link,
    )
    return {
        "success": True,
        "user_id": user_id,
        "balance": balance,
        "platform": platform,
    }


app.mount("/", StaticFiles(directory="web_app", html=True), name="web")
