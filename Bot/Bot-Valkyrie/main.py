import asyncio
import database
from bot import bot, DISCORD_TOKEN
from api import start_api
import os
from dotenv import load_dotenv

load_dotenv()

async def main():
    await database.init_db()
    await start_api()
    
    if not DISCORD_TOKEN or DISCORD_TOKEN == "your_discord_bot_token_here":
        return
        
    async with bot:
        await bot.start(DISCORD_TOKEN)

if __name__ == "__main__":
    try:
        asyncio.run(main())
    except KeyboardInterrupt:
        pass