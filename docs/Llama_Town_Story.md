# Llama Town — Game story and development specification
Working title | Draft 0.1

## Vision
Build a mobile multiplayer 3D farming and social life simulator. Players inherit a small plot near a lively city and build a livelihood, friendships and a home. No mandatory combat. The visual target is colorful stylized 3D with a fixed elevated aerial camera, compact natural-proportion characters, and modest pinch zoom (proposed 80–130% of default magnification). No over-the-shoulder camera.

## Opening story
The player arrives in a rural community, receives a starter home, seeds and tools, plants their first crop, harvests it and visits the city market. A tutorial introduces animal care, construction, friends and trading. The player chooses their own long-term goals.

## World and economy
Private persistent farms, permission-controlled visits, shared city instances, co-op village, forest and fishing lake. World map and minimap. City locations: NPC market, player exchange, seed shop, clothing shop, vehicle dealership, construction supply and blueprint office, furniture store, hospital, veterinary clinic, pet shop, restaurant, cafe, park and social dance club. NPC market always buys basic produce at a low floor price; player market supports listings and direct trades. Use server-validated inventory and atomic transactions. No real-money cash-out.
Vehicles: pickup, delivery truck, tractor, van, car; cargo capacities, parking and delivery fees.

## Farming and catalog
Proposed initial catalog, expandable through data rather than hard-coded logic. Growth times are real elapsed time, including offline time; tomato five minutes is the requested target. Other values are provisional.
| Crop | Growth |
|---|---|
| Tomato | 5 min |
| Lettuce | 5 min |
| Carrot | 10 min |
| Radish | 10 min |
| Corn | 15 min |
| Cabbage | 20 min |
| Potato | 30 min |
| Onion | 30 min |
| Eggplant | 45 min |
| Rice | 60 min |
| Wheat | 60 min |
| Chili | 60 min |
| Cucumber | 90 min |
| Strawberry | 2 h |
| Watermelon | 4 h |
| Pumpkin | 6 h |
| Sunflower | 2 h |
| Premium lavender, specialty grapes, rare flowers | 2–8 h |
Trees: apple, orange, lemon, mango, peach, pear, coconut, banana, cherry, oak, pine, maple, bamboo, flowering cherry and jacaranda. Proposed fruit-tree establishment 12–48 h; repeat harvest 4–24 h. Model seed, sprout, growing, mature and harvested stages. Watering, rain, fertilizer, greenhouse and irrigation. No severe offline crop penalties by default.

## Animals and pets
Farm animals: chicken, duck, cow, pig, goat, sheep, rabbit, horse, buffalo, goose, turkey, alpaca, bees. Pets: dog, cat, rabbit, parrot. Premium variants: rare chicken plumage, horse coats, alpaca colors and specialty livestock breeds. Each has feed, health, age, housing, production and optional breeding. Outputs include eggs, milk, wool and honey. Pets follow players and can visit friends. Illness can occur from poor care; provide warnings, vet visits and recovery, not irreversible loss by default. Production and breeding timers are configurable.

## Land and houses
Proposed free progression: level 1 20×20 tiles; level 10 30×30; level 20 40×40; level 35 60×60; level 50 80×80; level 75 100×100. Paid land expansions are permanent one-time purchases. Free houses use fixed floor plans, tiers 1–4 (starter, cottage, family house, luxury house). Furniture and decorations can be arranged, but rooms and structural walls are fixed. Paid architect unlock permits custom walls, room count, sizes, doors, windows, stairs and floors within owned area. Additional area may require a separate one-time purchase. Validate placement, walkability and entrances. Roof cutaway when entering interiors. Buildings: barn, coop, stable, greenhouse, shed, warehouse, garage, windmill, silo, workshop, well, animal pens, fences and paths. Construction materials include lumber, cement, blocks, steel, glass, roofing and paint. Construction takes time; friends may assist with permission.

## Characters and social
Customizable adult avatars: body base, face, eyes, hair, skin tone, clothing, shoes, hats, accessories and emotes. NPCs: mayor, merchant, veterinarian, doctor, builder, mechanic, tailor and cafe host. Free friendship, farm visits, gifts with notes, co-op watering/harvesting, fishing, photos, pet interactions and house visits. Owner controls visitor permissions; no stealing or unauthorized edits. Friends, regional and global leaderboards; seasonal trophies displayed inside homes. Rank farming and creativity separately; avoid paid advantages dominating competitive rankings.
Official romance is a paid one-time unlock; both adult players must consent. Dating, engagement, separately purchased wedding ring, marriage and optional shared household. Friendship remains free. Include blocking, reporting, privacy controls, age-appropriate access and no forced relationship interactions.

## Weather and needs
Shared regional weather forecast, sunny/rain/storm, day-night cycle. Rain waters crops. Hunger, energy and rest; food from cooking or restaurants; sleep at home or inn. Slow depletion and gentle productivity penalties, no offline punishment. Hospital and vet provide recovery. Forecast and needs displayed in HUD.

## Monetization
Free core farming, fixed house tiers, friendship and city access. Paid one-time land expansion, architect mode, romance unlock, wedding rings, premium crops and animals. Desired microprice PHP 1–5 equivalent; actual store price tiers, taxes and fees must be verified. Use platform billing where required; consider credit packs if tiny direct purchases are unsupported. Permanent entitlements must be server-verified; clearly distinguish consumables from permanent unlocks. No recurring rent. Premium crops/animals should emphasize variety rather than guaranteed ranking superiority.

## Art production manifest
Create individual 3D models (not just rendered images), with consistent scale, materials and pivots. Export GLB/FBX as appropriate. Character modular meshes and shared rigs; idle, walk, run, sit, eat, sleep, wave, water, plant, harvest, carry, drive. Animal idle, walk, eat, sleep, production and illness states. Each crop has growth meshes; trees have sapling, mature and fruiting states. Buildings use modular walls, roofs, doors, windows and interior furniture. Vehicles have wheels and cargo sockets. Provide thumbnails, collision meshes and mobile LODs. Existing farm illustrations are visual references, not production-ready assets.

## Claude implementation instructions
Act as lead game engineer. Use Unity with C# and mobile-friendly URP as proposed default; choose backend architecture after documenting tradeoffs. Use authoritative server for economy, timers, ownership and purchases; authenticated APIs, persistent database, realtime presence and scoped farm/city instances. Store catalog definitions separately from player state. Implement deterministic server timestamps, idempotent purchases, transactional trades, rate limits, backups and moderation. Do not fabricate completed assets or payment integration. Start with a playable vertical slice: avatar, starter plot, tomato planting and five-minute harvest, inventory, NPC sale, save/reload, aerial camera and bounded zoom. Then add multiplayer visits, animal care, building and house tiers, city, weather, vehicles, co-op, rankings, and finally verified monetization and romance. For each phase provide file tree, implementation, tests, setup instructions and acceptance criteria. Ask before irreversible architecture or spending decisions.

## Acceptance criteria
Player can create avatar, plant tomato, return after five minutes, harvest once, sell to NPC and retain balance after reconnect. Camera stays aerial throughout zoom. Visitors cannot alter farm without permission. Free house layouts remain fixed; architect entitlement unlocks structural edits. Purchases cannot be duplicated by retries. Pet illness is recoverable. Both players consent to official romance. No real-money advantage is required to enjoy core farming.

## Open decisions
Final title, exact catalog and prices, growth timers beyond tomato, regional definitions, server capacity, age policy, visual asset budget and billing rules. All provisional values require playtesting. This file is a development brief, not a completed game.

## Final approved overrides (take precedence over earlier draft)
Land: tier 1 free, tiers 2–5 coins, tiers 6–10 permanent one-time paid expansions. Barn and fence upgrades use coins. House tiles, walls and roof colors customizable; structural customization paid. Farm decor has coin and premium options. NPC buys low and sells high; player trades between these prices. No player restaurant business required. No stock spoilage or soil health. Enclosure cleaning takes three seconds. Animals may become sick but recover. Philippine tropical weather, ordinary rain no damage; proposed random repair chances 5% thunderstorm, 15% typhoon, minor damage only. Random treatable pests. Open-world town with roads, bikes, controllable vehicles, delivery income, shops, parks, hospital, vet and social venues. Target 3 GB RAM Android, 30 FPS subject to testing, low/medium/high graphics, streaming and low data usage. Fixed high aerial 3D camera, limited zoom. Premium avocado trees and rare horses. App icon: brown father llama and three brown sons, white mother llama, heads only, Llama Town title. Child-safe social features; romance restricted to adults. Exact prices and unapproved timers provisional.
