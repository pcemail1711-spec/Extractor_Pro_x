import asyncio
import json

import aiohttp

with open("appxapis.json", "r", encoding="utf-8") as f:
    data = json.load(f)

fixes = {
    "https://mathsmrinmoysirapi.classx.co": "https://mathsmrinmoysirapi.classx.co.in",
    "https://stenoshalaapi.classx.co": "https://stenoshalaapi.classx.co.in",
}
for item in data:
    if item.get("api") in fixes:
        item["api"] = fixes[item["api"]]

seen = set()
deduped = []
for item in data:
    key = (item.get("name", "").strip(), item.get("api", "").strip())
    if key not in seen:
        seen.add(key)
        deduped.append(item)


async def check_url(session, item, sem):
    async with sem:
        url = item["api"]
        try:
            async with session.get(
                url, timeout=8, allow_redirects=True
            ) as resp:
                return item, resp.status, None
        except (aiohttp.ClientError, asyncio.TimeoutError) as e:
            return item, None, type(e).__name__


async def main():
    sem = asyncio.Semaphore(40)
    working, broken = [], []
    async with aiohttp.ClientSession() as session:
        tasks = [check_url(session, item, sem) for item in deduped]
        for fut in asyncio.as_completed(tasks):
            item, status, err = await fut
            if status is not None and status < 500:
                working.append(item)
            else:
                broken.append({**item, "status": status, "error": err})

    with open("appxapis_clean.json", "w", encoding="utf-8") as f:
        json.dump(working, f, indent=4, ensure_ascii=False)
    with open("appxapis_broken.json", "w", encoding="utf-8") as f:
        json.dump(broken, f, indent=4, ensure_ascii=False)
    print(f"Working: {len(working)} | Broken/Unreachable: {len(broken)}")


asyncio.run(main())
