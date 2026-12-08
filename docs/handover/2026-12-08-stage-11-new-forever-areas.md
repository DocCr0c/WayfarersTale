# Handover stage 11 – New WoW: Forever areas

Date: 2026-12-08

## Done

- The QuestieDB import now also reads QuestieDB's Forever correction providers (generated base, client traces,
  Forever fixes, Horde dynamic fixes) in a sandbox (PR #80). Forever's own quests, NPCs, items and objects exist only
  there. Rows the raw tables already have are never changed: all 2303 existing quests and names stayed identical.
  QuestieDB's `0` for "no previous/next quest" is dropped (PR #81).
- New import areas and zone names in both languages: Mount Hyjal (with Elderwild), Riverglades, Zephras Isle,
  Shen'dralas, Darkspear Islands and the new dungeons (PR #80).
- Stories in German and English, 405 quests:

  | Area | Quests | PR |
  |---|---|---|
  | Mount Hyjal | 41 + 40 + 40 | #82, #83, #84 |
  | Riverglades (PR #85 also has 3 Krol'dok Stronghold quests) | 47 + 49 | #85, #86 |
  | Shen'dralas, Darkspear Islands | 38 + 8 | #87 |
  | Zephras Isle (Horde Skyborne start) | 46 + 45 | #88, #89 |
  | New dungeons: Dalaran, Drowned City, Blackmaw Hold, Ruins of Lordaeron, Alcaz Prison, Shaper's Terrace, Excavation Site, Krol'dok Stronghold, Hall of Thanes | 3 + 48 | #85, #90 |

  The addon now has stories for 1809 quests.
- Every text had an independent second review (Wowhead Forever quest page, QuestieDB facts, client names, NPC
  genders, spoilers, Horde perspective, language). About a third of the drafts were corrected, mostly invented
  details, German case around name placeholders and unconfirmed genders.

## Scope and count

Counted from QuestieDB Forever with corrections applied: quests in the new areas that a Horde character can take
(race mask with Horde races, or no mask and a giver friendly to the Horde), without class quests, repeatables and
the 150 repeatable Craftsman's Writs (area "Crafting"): 411 one-time quests. 405 got a story.

Skipped: 98910, 98911, 98912 (Darkspear care packages, reward bags), 98426 ("REUSEME", no content), 95056 (not
implemented, objective "Escort NAME"), 92067 (Wowhead shows a placeholder text from another quest; no reliable
story). Also skipped: the repeatable "Conflict at Darkspear Islands" turn-ins and the Zephras Isle class quests.

## Decisions

- Quests are filed by QuestieDB's area; Elderwild's one quest (96622) is filed under Mount Hyjal with zone 616.
- German zone names as the client writes them: Hyjal ("auf dem Hyjal"), Flusslanden ("in den Flusslanden"),
  Insel Zephras, Shen'dralas, Darkspear-Inseln, Versunkene Stadt, Schwarzschlundfeste, Ruinen von Lordaeron,
  Gefängnis von Alcaz, Terrasse des Formers, Ausgrabungsstätte, Feste Krol'dok, Halle der Thanen.
- Names placed through placeholders are not declined in German; where a sentence needed another case or a plural,
  the name is written out or described.
- Names without a confirmed German client form are described, not translated (Elderwild, Nordrassil Lodge, Ashen
  Reign, Windstead, Windsong Lake, Violet Citadel). Al'Akir and Windlord stay English.
- Zephras Isle is told for a Horde-aligned Skyborne (Windshapers); shared quests read neutral.
- Quests whose giver QuestieDB marks Alliance-friendly but that Horde players reach through the zone's main story
  (Mount Hyjal 92500, 93773, Ketharas) are kept and written neutrally.
- Darkspear Islands copies of the same quest at different levels share one text.

## Not tested

- Everything in the real WoW: Forever client.

## Follow-up

- The new import also brings Forever-only quests in zones that already have stories: about 350 one-time quests a
  Horde character can take (most in Undercity, Azshara, Mulgore, Desolace, Tirisfal Glades, Feralas, Durotar), some
  of them probably Season of Discovery leftovers. They were never counted before because the old import read only
  the raw tables. Worth sorting before the next story stage.
- No zone introductions yet for the new areas.
- Gender unconfirmed (texts avoid pronouns): Hyacinth, Zet'gan, Yashiro, Eluneth, Brerufa, Fennar, Suma, Thobon,
  Kal'tinzan, Tran'gul, Hamur, Tan'jani, Fimbo, Na'zok, Hagiak, Thark, Mez'dan, Rexxie Copperclutch.
- The German client calls Jorel "Druidin der Nachtklaue", the quest texts say "he"; the stories follow the quests.
