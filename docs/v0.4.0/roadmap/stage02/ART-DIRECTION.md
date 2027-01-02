# Stage 02 art direction — optimized semi-realism

## Product look
Original semi-realistic driving game, not a clone of another game. Maintain recognizable blue hatchback, camera framing, asymmetric cockpit, GPS, gameplay and six biomes. Prefer purposeful believable construction, subtle worn matte materials, readable silhouettes, and natural light over gratuitous detail. No toy-like cubes, neon sci-fi, plastic shine everywhere, overblown highlights, unnecessary decorative UI or heavy effects. The near field matters much more than unreachable scenery. Match existing scale and color as a baseline; refinement must feel like the same game made substantially more believable.

## Hands visual brief
[Original generated concept sheet](robotic-hands-direction.png) is an illustrative mood/shape reference (AI-generated for this project on 2027-01-02, not a runtime texture, game screenshot, 3D asset, anatomy authority, or owner-approved design). Follow the written spec where the image disagrees. No copying existing game/IP assets. Create original real 3D assets and verify geometry. Dark graphite, satin gunmetal joints, black elastomer pads, inset compact articulated hinges, fabric cuffs. Five correctly proportioned fingers with natural thumb opposition and realistic knuckle spacing. Finger shells follow natural anatomy; no claws, exposed wires, oversized mechanical joints or glowing lights. Driver and navigator share material and form language; grips differ. See [hands protocol](HANDS.md).

## Cabin and vehicle
- Retain approved vehicle silhouette/blue exterior, seat positions, camera FOV and operational control locations. Use real panel volume, separate dash, pillars, doors, seats, roof/headliner, console, wheel rim/spokes, instruments, vents, levers and window seals.
- Make instrument faces readable at actual game resolution and in darkness; subtle emissive indicator where needed, no new HUD layout/settings. Use plausible roughness, edge bevels and seams rather than fake photorealistic texture pasted on flat geometry. Maintain reachable steering wheel and GPS hand positions; no object intersections.
- Garage: improve visible body shell, wheel arches, trim, interior volume and lighting; remove flat blue void. Keep UI navigation/layout for Stage 05. Do not change chassis collision, speed, damage, physics or input.

## Windshield / mirrors
Dried dirt is physically on glass; organic irregular flakes and streaks at multiple scales, no corkboard appearance, no camera-overlay pattern. View changes follow glass UV and perspective. Preserve existing visibility restrictions and co-op role dependence. Wipers affect only transient rain in real swept sectors; dried dirt never vanishes. Rain/tunnel/night maintain legibility; no new gameplay modes. Mirrors have three distinct directionally coherent rear views, correct perspective cues and stable content, low-cost refresh/quality fallback. Never use mirror imagery to reveal forward route or navigator GPS.

## Environment palette & variation
| Existing biome | Shape / material / light character |
|---|---|
| Forest | Layered mixed trees, earthy shoulders, varied undergrowth; muted greens, natural canopy. |
| Mountains / serpentine | Varied rock ridges/strata, desaturated stone, edges/guardrails legible; avoid stretched cliffs. |
| Desert | Ochre, sand and weathered rock, sparse varied plants, non-blinding sand; dust color restrained. |
| Winter | Cool gray-blue and snow accents, distant contrast, readable road/shoulders; no pure-white washout. |
| Villages | Varied modest building volume, warm plaster/wood and grounded roadside detail; no new obstacles/collisions. |
| Coast | Cool sea/sky tones, weathered stone, coastal foliage; shoreline and road distinct. |

Verify actual RU/EN names from current code. Maintain deterministic existing route, feature placements and collision. Visual variety driven by stable seed not per-frame RNG. Blend verge/road and biome seams, correct tile scale and UV stretch, vary trees/bush silhouettes/tints/batched instances. Near/mid/far economical LOD; no duplicate expensive assets per chunk.

## Light and motion
Dawn/dusk, noon, dark night, wet and tunnel are separate acceptance scenes. Keep useful headlight cone and road visibility; dark cabin retains dials and grip readability. Use existing Compatibility-safe material/lighting/shader paths, mipmaps/filter where appropriate, restrained grade, correct material response. No renderer swap, SSR/SSAO or demanding volumetric effects. Test actual exported render, not only high-quality editor close-ups.
