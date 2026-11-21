from aiohttp import web
import database
import hmac
import logging
import os
from dotenv import load_dotenv

load_dotenv()

API_SECRET_KEY = os.getenv("API_SECRET_KEY")

# The secret ships inside the executor script, so it does not prove the caller is
# the website. log_generate posts to the staff log channel, so only the website
# server (and this box) may call it.
LOG_GENERATE_ALLOWED_IPS = {"127.0.0.1", "203.170.190.137"}

log = logging.getLogger("api")

async def auth_middleware(app, handler):
    async def middleware_handler(request):
        auth_header = request.headers.get("Authorization") or ""
        if not API_SECRET_KEY or not hmac.compare_digest(auth_header.encode(), API_SECRET_KEY.encode()):
            return web.json_response({"error": "Unauthorized"}, status=401)
        return await handler(request)
    return middleware_handler

app = web.Application(middlewares=[auth_middleware])

async def handle_check_token(request):
    token = request.query.get("token")
    place_id_str = request.query.get("place_id")
    map_name_param = request.query.get("map")
    
    if not token:
        return web.json_response({"valid": False, "error": "Missing token parameter"}, status=400)
        
    # Check token and map permission
    # We first need to know what map this PlaceID belongs to
    target_map_name = None
    if place_id_str:
        try:
            place_id = int(place_id_str)
            # Find which map this ID belongs to
            all_maps = await database.get_all_maps()
            for m in all_maps:
                if m["place_id"] == place_id:
                    target_map_name = m["map_name"]
                    break
        except ValueError:
            return web.json_response({"valid": False, "error": "Invalid place_id format"}, status=400)
    
    # If no place_id, fallback to map_name_param if provided
    final_map_name = target_map_name or map_name_param
    
    token_check = await database.validate_token_and_map(token, final_map_name)
    
    if not token_check:
        return web.json_response({"valid": False, "error": "Invalid or inactive token"}, status=404)
        
    user = token_check["user"]
    has_perm = token_check["has_perm"]
    
    if final_map_name and not has_perm:
        # Fixed error code so the Luau checker can render its own message.
        return web.json_response({
            "valid": False,
            "error": "No Permission",
            "map_name": final_map_name
        }, status=403)
        
    return web.json_response({
        "valid": True,
        "discord_id": user["discord_id"],
        "discord_name": user["discord_name"],
        "map_name": final_map_name,
        "roblox_user_id": user["roblox_user_id"]
    })

async def handle_bind_token(request):
    try:
        data = await request.json()
        token = data.get("token")
        roblox_user_id = data.get("roblox_user_id")
        
        if not token or not roblox_user_id:
            return web.json_response({"error": "Missing token or roblox_user_id"}, status=400)
            
        token_check = await database.validate_token_and_map(token)
        if not token_check:
            return web.json_response({"success": False, "error": "Invalid token"}, status=404)
            
        user = token_check["user"]
        current_roblox_id = user["roblox_user_id"]
        
        if current_roblox_id != 0 and str(current_roblox_id) != str(roblox_user_id):
            return web.json_response({
                "success": False, 
                "error": "Token is already bound to another account"
            }, status=403)
            
        success = await database.bind_roblox_user(token, roblox_user_id)
        if success:
            return web.json_response({"success": True})
        else:
            return web.json_response({"success": False, "error": "Failed to bind token"}, status=500)
            
    except Exception:
        log.exception("bind_token failed")
        return web.json_response({"error": "Bad request"}, status=400)

async def handle_log_generate(request):
    # Called by the website after it auto-generates redeem keys during restock,
    # so those generations also land in the Discord log channel.
    if request.remote not in LOG_GENERATE_ALLOWED_IPS:
        return web.json_response({"error": "Forbidden"}, status=403)
    try:
        data = await request.json()
        from bot import log_generate
        await log_generate(
            data.get("actor", "Website"),
            data.get("map_name", "unknown"),
            int(data.get("amount", 0)),
            int(data.get("uses", 1)),
            data.get("duration_days") or None,
            source="Website",
        )
        return web.json_response({"success": True})
    except Exception:
        log.exception("log_generate failed")
        return web.json_response({"success": False, "error": "Bad request"}, status=400)

app.router.add_get('/api/check_token', handle_check_token)
app.router.add_post('/api/bind_token', handle_bind_token)
app.router.add_post('/api/log_generate', handle_log_generate)

async def start_api():
    host = os.getenv("API_HOST", "0.0.0.0")
    port = int(os.getenv("API_PORT", 8080))
    runner = web.AppRunner(app)
    await runner.setup()
    site = web.TCPSite(runner, host, port)
    await site.start()
