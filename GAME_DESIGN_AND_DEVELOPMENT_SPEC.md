# Forty Days
## Game Design and Development Specification

**Pre-production revision with gloomy cartoon pixel art and household ledger · GEC2110**

| Build target | Final design |
|---|---|
| Team and duration | Four students, seven working days |
| Format | Original 2D point-and-click household survival game with historical horror |
| Scope | One room, eight five-day turns, eight original encounters, six preset supply entries, three individual household conditions, one optional supply trip, five endings |
| Platform | Godot 4.7.2 Standard, Compatibility renderer, offline Windows x86-64 |
| Design rule | Every run opens on the same household and stock. A single optional trip can replenish the existing Food entry. |

**Contents**

1. [Executive Summary and Game Overview](#1-executive-summary-and-game-overview)
2. [Assignment Requirements and Rubric Alignment](#2-assignment-requirements-and-rubric-alignment)
3. [Historical Research and References](#3-historical-research-and-references)
4. [Historical Content-to-Gameplay Mapping](#4-historical-content-to-gameplay-mapping)
5. [Complete Game Design and Gameplay Mechanics](#5-complete-game-design-and-gameplay-mechanics)
6. [Level-by-Level Design](#6-level-by-level-design)
7. [Characters, Narrative, Dialogue, and Events](#7-characters-narrative-dialogue-and-events)
8. [Visual and Art Direction](#8-visual-and-art-direction)
9. [Complete 2D Asset Inventory](#9-complete-2d-asset-inventory)
10. [AI Asset-Generation Prompts](#10-ai-asset-generation-prompts)
11. [Godot 4.x Technical Design Specification](#11-godot-4x-technical-design-specification)
12. [UI, Controls, and Player Interactions](#12-ui-controls-and-player-interactions)
13. [Four-Person Team Responsibilities](#13-four-person-team-responsibilities)
14. [Seven-Day Development Roadmap](#14-seven-day-development-roadmap)
15. [Minimum Viable Game and Scope Priorities](#15-minimum-viable-game-and-scope-priorities)
16. [Testing and Acceptance Criteria](#16-testing-and-acceptance-criteria)
17. [Development Agent Handoff Specification](#17-development-agent-handoff-specification)

## 1. Executive Summary and Game Overview

On 19 September 1665, the Ward household hears a key turn outside its door. Thomas Ward has a fever. The parish examiner suspects plague, and the family’s movements are now under watch. You play Margaret Ward, a mender who must keep herself, Thomas and their daughter Nell going on what they already have. The door brings orders, requests and news. Inside, three people decide whose bowl gets filled and how to use the last of the oil, vinegar and money. On Day 21, Thomas may risk a single trip to look for provisions.

**Historical question.** How did household confinement, uncertain medical knowledge and unequal access to money, relief and work shape what a working household could do during the Great Plague of 1665?

### 1.1 What carries over from the main inspiration

Robot Gentleman’s original *60 Seconds!* describes a survival phase where a family lives on its supplies, rations food and water and reacts to unexpected events in a fallout shelter. That phase is the main design reference for *Forty Days*. The relevant qualities are the rhythm of read, decide and advance, the pressure of spending scarce supplies on particular family members, and the way a decision can affect several later turns. [Steam listing](https://store.steampowered.com/app/368360/60_Seconds/) · [Robot Gentleman](https://robotgentleman.com/60seconds/)

| Inspiration | Forty Days design |
|---|---|
| Survive inside one confined setting with limited supplies | A locked City house and an identical six-entry household stock on every start. The game starts when the household is shut in. |
| Decide who receives food and confront shortages | Three named condition cards. Select up to one portion per person each turn. You can preserve portions now and see who bears the cost later. |
| Make difficult event choices using items already on hand | Oil, vinegar, blanket, coin and the mending kit unlock or alter options. Spending oil now can remove an option two turns later. |
| Discover consequences as time passes | The turn close shows what happened to each person. A request or gift can lead to an earlier contact returning with words, time or support. |
| Replay to see how the household fares under different choices | Same eight core encounters and historical evidence. An optional trip can add food, prompt an official return, or lead to a new suspected case. The illustrated room and ledger show the consequences. |
| A shelter view gives way to a large physical reading surface | The Wards’ room fills the screen between decisions. Their mending ledger is a clickable object and opens into a dated, ruled writing surface. A clear strip of room remains on the right. |

**Starting stock is fixed.** The player begins inside the shut house. The optional Day 21 trip is a decision card. The journey and its outcome are told through dialogue, a change to Thomas’s card, and the ledger. A successful trip adds portions to a familiar inventory entry. The room, event sequence, cartoon pixel art and interface are original to *Forty Days*. The two supplied *60 Seconds!* screenshots guide the rhythm of looking around and opening a large book. The distinct production brief is in §8.

### 1.2 Player promise and project boundaries

| Element | Decision |
|---|---|
| Audience | University students outside history and other young adults with no prior knowledge of seventeenth-century London. |
| Loop | See the date and each person’s condition. Resolve one encounter. Make the optional trip decision on Turn 5. Allocate food among household members who are present and alive. Read the consequences and advance five days. |
| Hook | Eighteen portions cover up to twenty-four servings. A single five-day absence can yield three more portions. An unauthorised trip can also bring Thomas home under guard or be followed by an illness that changes the ending. |
| Playtime and difficulty | 14–20 minutes on a first run including notes, 9–14 on replay. Moderate pressure, no real-time response timer, visible resource effects and one optional decision with disclosed risks. |
| Goal and stakes | Keep the household alive and get through confinement. How people recover, whether their watch continues and what they can do afterwards shape the outcome. |
| Endings | **Enough to Begin**, **At the Threshold**, **We Needed Help**, **Still Under Watch**, and **One Less at the Table**. The first three use the baseline release date. The new illness and fatal branches end the game at Day 40 with the house still shut. |
| Atmosphere | A gloomy plague-shut house with scarce hearth light, shuttered neighbours, the watchman at the door and a quiet street. Hand-placed cartoon pixel art gives the Ward household expressive faces and readable silhouettes. The dated ledger and the changing room keep the ongoing epidemic present. |
| Learning | Explain the four-week wait after symptoms ease, name how means or support changed a choice, and explain what the weekly death count can establish. Recognise the distinction between documented practice and the invented household. |

Person-by-person rations remain the core of the game. The optional trip makes a shortage decision matter across several turns. The premise is one household already shut in after Thomas falls sick with suspected plague.

## 2. Assignment Requirements and Rubric Alignment

Authority is the attached *GEC2110 Term Project — Public History: Bringing History to a Non-Specialist Audience* brief, including its grading table. The supplied proposal informs design. No syllabus was supplied. The brief allows any topic and a complete small project or a substantial usable prototype, with the **submission scope agreed with the instructor in advance**. It specifies group work with the same classmates as the presentations. The course submission is **one upload per group to BB by Friday, December 18, at 23:59**. The year 2026 is inferred from the course context. The brief gives no timezone, file scheme, page count, mandatory live presentation, platform, or separate AI disclosure rule. Use BB’s displayed deadline for the upload. Windows, a rehearsal and a compact package are team planning decisions.

### 2.1 Grading checklist

| Done | ID and criterion | Weight | Concrete evidence for grading |
|---|---|---:|---|
| ☐ | R01 Historical quality | 30% | Primary City orders and mortality bill drive E01, E04, E07 and E08. Research in §3 supplies dates, institutions and limits. The debrief separates evidence, interpretation and reconstruction. Member B verifies all public historical claims. |
| ☐ | R02 Clarity of purpose | 10% | The intro states the setting and household stakes. The accompanying report states the question, significance and audience in §1, explains their background and gives the learning objectives. |
| ☐ | R03 Public communication | 20% | Short ledger entries, accessible room hotspots and readable person and supply views, untimed controls, keyboard and mouse access, captions, readable source notes and exact previews. Non-history playtesters explain the work of the watchman, the medical ambiguity and the role of unequal means. |
| ☐ | R04 Effective use of format | 10% | Person-by-person rations and finite item choices show how restrictions affect the members of one family differently. Public duties, neighbourly support and work prospects affect the outcome. The debrief connects a decision from that run to evidence. |
| ☐ | R05 Creativity and feasibility | 10% | One reusable room, eight core events, eight ration decisions, a single offscreen trip and five text-and-light endings, a concrete asset budget, an end-to-end playable build by development Day 3 and a Windows release candidate by Day 6. |
| ☐ | R06 Critical reflection | 15% | Report discusses source bias, competing explanations, what the model simplifies, why this viewpoint was selected and what changed after testing. In-game debrief asks about public obligations, constrained choices and missing voices. |
| ☐ | R07 Collaboration | 5% | Four named contributors to be filled in, separate system ownership, paired reviews, a shared decision and asset log, and a brief individual contribution statement in the submission. |

### 2.2 Submission package and report plan

| Component | Ready when | Owner |
|---|---|---|
| Public-facing project | Windows x86-64 distributable launches offline after extracting to a clean folder. Include a short run guide with system target, controls, content note and expected playtime. | D packages, A verifies |
| Accompanying report | Covers historical focus, research and gaps, audience, format and design, content decisions, intended learning, evaluation and teamwork. Include observed playtest feedback and an actual change where available. | B edits, all contribute |
| Bibliography and credits | Bibliography within the report. Include authors, titles and source URLs. Credit quotations, borrowed images, audio, fonts and other materials. Retain relevant licences. Document AI-assisted work and human review as a team choice. | B bibliography, C and D media |
| Contribution statement | Four short entries naming each person’s verified outputs, review responsibilities and collaboration. Can sit in the report. | Each member writes, B compiles |
| BB upload | Check that the agreed scope, report and bibliography are there and the executable can be retrieved. If BB accepts a single file, package the four components together. Follow any instructor-specified upload format. | D coordinates the one submission |

On development Day 1, the team lead should send the instructor a short description of the complete one-room game and planned package for scope agreement. Use §§1–4 in that description. A technical appendix, slides, trailer and public website are outside the core submission. The two-minute rehearsal in §14 prepares someone to explain the project if the course asks.

Report writing is part of the seven-day workload. Use one section per brief question. For evaluation, present actual responses or identify missing evidence explicitly. Compare why a well-financed household might have avoided the Ward family’s situation without treating varied experiences as a single class rule. Discuss how each person experiences confinement differently, what Weariness and a constrained pantry simplify, and how the optional trip represents the pressure to defy an order for necessities. Discuss why the game’s probabilities are design choices, why an illness noticed after the trip does not establish where it began, and how the City orders provided for relief.

## 3. Historical Research and References

### 3.1 Background, governing context and chronology

London had experienced repeated plague epidemics before 1665. The 1665 outbreak unfolded in a growing metropolitan area whose legal geography included the City, its surrounding liberties and other jurisdictions, including Westminster and Middlesex. Cheapside places the fictional family within the City whose orders the game uses. The Bills of Mortality covered a broader area than the walled City, so the number on the bill belongs to the reporting area. Working households could face lost earnings and interrupted trade while some people with money, connections or somewhere to stay left London. Research based on parish-level registers finds changing inequalities in epidemic mortality and often early elevated mortality in poorer northern suburbs. Parish patterns cannot identify the resources or fate of an individual family. [H01, H02, H04, H06, H07]

| Date or period | Documented context | Use in game |
|---|---|---|
| Earlier seventeenth century | Plague recurred. The City’s 1665 printed orders referred back to authority under James I to appoint officers and organise control and relief. | The watchman speaks as a parish official carrying out an established practice. |
| Spring 1665 | Officials and physicians responded to growing concern. The Crown asked the College of Physicians to update its plague advice. | Medical advice reaches the room as ordinary talk, filtered by the people who can get to the door. |
| 7 June 1665 | Samuel Pepys recorded marked doors in Drury Lane and described using tobacco after seeing them. His diary represents a literate official’s perceptions. | Historical verification of the mark and fear. Pepys never appears or narrates the Wards’ life. |
| Summer to early autumn 1665 | The City’s Lord Mayor and aldermen issued plague orders during 1665. Households were watched, and some Londoners with means left. Charles II’s court eventually moved to Oxford. | E01 applies City duties. E05 compares the family’s options to a household with the means to leave. |
| 19–26 September 1665 | The weekly bill recorded 7,165 deaths attributed to plague, the highest weekly figure in the 1665 series. | In E07 the watchman reads selected figures from that earlier bill through the door. The reading is invented. |
| 19 September–28 October 1665 | **Fictional household timeline**. The last visible sign of Thomas’s first fever is on 30 September. If the examiner records no further suspected case, the household waits 1–28 October inclusive and opens on 29 October. The optional trip, later illness and revised clearance are fictional branches. | Eight five-day turns. The timeline belongs to this household. |
| Late 1665 into 1666 | Mortality declined, and Charles II returned by February 1666. A separate Crown proclamation dated 11 May 1666 ordered forty-day house closures after removal of the sick under its stated provisions. Plague deaths declined substantially before the September 1666 Fire and continued afterwards. | Debrief can situate household release within a much longer outbreak. There is no Fire sequence. |

Chronology sources. [H01, H03, H04, H05, H06, H08]

### 3.2 Who had power, who did the work and who paid

| Actor or institution | Evidence and competing interests | What the player sees |
|---|---|---|
| Lord Mayor and aldermen | Published City measures covering reporting, marking, access, provision and other controls. They acted to limit perceived contagion and maintain public order. A prescriptive text describes intended conduct. | Reconstructed order caption and a watchman enforcing it. |
| Parish examiner and constable | Examiners inquired into cases, could restrain access when uncertain and could direct the constable to shut an infected house. Constables oversaw closures and watches. | Examiner offscreen. Watchman reports the examiner’s assessment and brings word of clearance. |
| Watchmen | The City text assigns a day and night watch, with duties to keep people in and attend to needs. The printed order calls for supply paid by the household if able and at common charge if unable. | Elias Pike is the day watchman the game hears. The night watch is implied. He relays information and can follow up on the household’s need. The game’s only possible stock addition comes from Thomas’s fictional trip. The official duty to provide necessities is part of the historical account. |
| Searchers and surgeons | The text specifies women searchers to inspect the dead and report likely cause. It describes surgeons assisting and being available to investigate cases. Their work helped produce official categories under limited diagnostic knowledge. | Mentioned in the historical glossary and E07. They do not diagnose Thomas onscreen. |
| Parish clerks | Parish reports were compiled into weekly bills by the Company of Parish Clerks. Misclassification, missing records and coverage limits affect how the counts can be read. | E07 uses a recorded figure and a second category to pose an evidence question. The bill supplies context. |
| King, court and more mobile residents | The Crown solicited physician advice. Charles II and his court left London during the epidemic. Access to alternative lodging, transport and money mattered. Some less affluent people tried to leave too. | Court news is heard secondhand. The player never meets the king. |
| Working families, neighbours and suppliers | The cost of being confined depended on interrupted earnings, cash and available support. Purchases, public provision and personal help were different ways to obtain necessities. The specifics of this lane and family are fictional. | The Wards can draw on a parish enquiry, a neighbour’s time or a prospect of paid work. They manage a tight starting pantry. A single offscreen trip can yield additional provisions. |

Sources for roles and the context of relief. [H01, H04, H06, H07, H09, H13]

### 3.3 Medical knowledge, records and interpretation

- **Disease and transmission.** Modern archaeological evidence at Liverpool Street identified DNA of *Yersinia pestis* in remains associated with the outbreak. The contributions of different transmission routes in historical epidemics remain debated. Dean and colleagues modelled human ectoparasites in several outbreaks, and a published response questioned how strongly the models distinguish explanations. Excavation evidence identifies an organism. It cannot reconstruct transmission in this fictional room. The game models the family’s ability to cope with confinement. [H10, H11, H12]
- **Contemporary understandings.** Explanations and practices included fear of corrupted air, concern about contagion from people or goods, and appeals to Providence. The Royal College and contemporary publications recommended measures involving smells, among other advice. Pepys describes his own precaution, which gives evidence of conviction or fear. In E02 and E07, vinegar already in the house can be used for reassurance. The change to Weariness represents reassurance alone. Thomas’s first fever follows a fixed timeline. The optional trip can be followed by another suspected case. Comfort choices affect Weariness alone. [H01, H03, H09]
- **Counting the dead.** The game uses 7,165 attributed to plague and 101 listed as spotted fever in the 19–26 September bill. The numbers are assigned causes in a specific record. There is uncertainty over misclassification and a difference between recorded totals and estimated mortality. The Folger gives 68,596 recorded plague burials for the year. The London Museum weekly-object description gives a conflicting annual figure while its collection story shows a contemporary commemorative figure of 68,596. Keep annual totals out of game text. The weekly figure is the evidence the player handles. [H04, H06, H08]
- **Policy and variation.** The game follows the City clause calling for four weeks after all are well. The text’s watch clause reads “four Weeks after all be whole.” Separate passages cover sequestration of the sick, the airing of goods and limited exceptions for transfers. The 1666 Crown order in H05 supplies a separate formulation, including forty-day closures with stated conditions. The baseline Wards spend twelve days under the initial closure and twenty-eight more under watch. The City orders provided for the return of a person who left an infected house without permission and left punishment to local authority. In the game, Thomas can be brought back by parish officers. The parcel, Weariness effect, later illness, death and exact course of any renewed watch are reconstructions. The illness branches leave the date of clearance pending another decision by the examiner. [H01, H13] [H01, H05]
- **Consequences and significance.** At household scale the immediate costs include interrupted work, shortage, reliance on neighbours and lasting obligations. At city scale officials coordinated relief and controls while compiling an imperfect statistical record. The decline preceded the Fire. The game has no basis for calculating how many deaths the City policy prevented or what caused the epidemic’s decline. These limits belong in the report and the debrief. [H04, H05, H06, H07, H13, H14]

### 3.4 Source register

The identifiers below also key the content map and in-game source cards. Follow the links for fuller context. Institutional catalogue images serve as research references. Their reuse terms must be checked independently if media is copied into the build.

| ID | Source, date and type | Evidence and limitation |
|---|---|---|
| H01 | City of London, *Orders conceived and published by the Lord Maior and Aldermen … concerning the infection of the plague*, 1665. [Wellcome catalogue](https://wellcomecollection.org/works/qrjzrtv5) · [Primary text transcription](https://www.gutenberg.org/ebooks/72934) | Examiner, constable, day/night watch, door mark, common charge, return of people who leave shut houses, reporting of suspicious illness and the four-week clause. Consult “Every visited House to be watched” and “The Examiners Office.” A law establishes prescribed conduct. |
| H02 | London Museum, *The Great Plague of 1665*, Cheapside image and London context. [Curatorial overview](https://www.londonmuseum.org.uk/collections/london-stories/the-great-plague-of-1665/) | Local geography and scenes of response. Use the overview’s qualitative discussion and independently checked figures. The page has inconsistent population wording. |
| H03 | Samuel Pepys, diary, 7 June 1665. [Historical edition, archive scan](https://upload.wikimedia.org/wikipedia/commons/b/b3/Leaves_from_the_diary_of_Samuel_Pepys_%28IA_leavesfromdiaryo00pepy%29.pdf) | First-person observation of marked doors in Drury Lane and Pepys’s response. His social position and location limit generalisation. |
| H04 | Worshipful Company of Parish Clerks, *London’s dreadful visitation*, 1665, London Museum item 42.39/143a. [Weekly bill record](https://www.londonmuseum.org.uk/collections/v/object-119092/londons-dreadful-visitation/) · [Bound collection record](https://www.londonmuseum.org.uk/collections/v/object-466888/londons-dreadful-visitation-or-a-collection-of-all-the-bills-of-mortality-for-this-present-year/) | 19–26 September weekly counts and how they were gathered. The catalogue’s annual figure differs from H08. The item image carries a museum credit. |
| H05 | Charles II, *Rules and orders for preventing the spreading of the Plague*, 11 May 1666. [National Archives document](https://www.nationalarchives.gov.uk/education/resources/great-fire-of-london-examine-the-evidence/preventing-the-plague-in-may-1666/) · [Transcribed source in teaching pack](https://cdn.nationalarchives.gov.uk/documents/education/plague.pdf) | Distinct Crown wording about forty days. The National Archives also places falling mortality before the Fire and records continuing deaths afterwards. |
| H06 | London Museum, *The Great Plague of 1665*. [Curatorial overview](https://www.londonmuseum.org.uk/collections/london-stories/the-great-plague-of-1665/) · The National Archives, *Great Fire of London, 1666*. [Oxford Gazette context](https://www.nationalarchives.gov.uk/education/resources/significant-events/great-fire-of-london-1666/) | Flight, continued epidemic and the court’s move. Wide social contrasts establish plausible circumstances, with variation in who left and who stayed. |
| H07 | Neil Cummins, Morgan Kelly and Cormac Ó Gráda, “Living standards and plague in London, 1560–1665,” *Economic History Review* 69 (2016), 3–34. [Economic History Society summary](https://ehs.org.uk/article/living-standards-and-plague-in-london-1560-1665/) · [DOI](https://doi.org/10.1111/ehr.12098) | Register-based analysis of repeated outbreaks and spatial inequalities. Its summary supports the area-level claims here. |
| H08 | Folger Shakespeare Library, *Open City: London, 1500–1700*. [Exhibition research materials](https://folgerpedia.folger.edu/Open_City%3A_London%2C_1500%E2%80%931700_exhibition_material) | General annual burial tally. Compare coverage and cataloguing to H04. |
| H09 | Royal College of Physicians Museum, “For the cure of the plague.” [Physicians’ advice](https://history.rcp.ac.uk/blog/cure-plague) · Wellcome Collection, “Deadly stinks and life-saving aromas in plague-stricken London.” [Smells and plague](https://wellcomecollection.org/stories/deadly-stinks-and-life-saving-aromas-in-plague-stricken-london) | Royal commission, contemporary advice and corrupted-air beliefs. These sources ground beliefs and vocabulary. |
| H10 | Museum of London Archaeology, “1665 Great Plague bacterium DNA identified for the first time.” [Liverpool Street archaeological evidence](https://www.mola.org.uk/discoveries/news/1665-great-plague-bacterium-dna-identified-first-time) | Organism identified in sampled remains. |
| H11 | Katharine R. Dean et al., “Human ectoparasites and the spread of plague in Europe during the Second Pandemic,” *PNAS* 115 (2018), 1304–1309. [Open article](https://pmc.ncbi.nlm.nih.gov/articles/PMC5819418/) | Modelling study, useful for understanding the continuing question of transmission routes. |
| H12 | Sang Woo Park et al., “Human ectoparasite transmission of the plague during the Second Pandemic is only weakly supported by proposed mathematical models,” *PNAS* 115 (2018). [Published comment](https://pubmed.ncbi.nlm.nih.gov/30076235/) | Sensitivity and identification critique. Useful alongside H11. |
| H13 | Daniel Defoe, *A Journal of the Plague Year*, 1722. [Toronto Metropolitan University edition](https://pressbooks.library.torontomu.ca/plagueyear/chapter/a-journal-of-the-plague-year/) | Retrospective literary reconstruction with accounts of formal and private relief and a reprint of 1665 orders. Use H01 for the legal text. Treat narrative accounts as mediated testimony. |
| H14 | Paul Slack, *The Impact of Plague in Tudor and Stuart England*. [“Metropolitan crises”](https://academic.oup.com/book/51044/chapter-abstract/420470595) · [“The end of plague 1665–1722”](https://academic.oup.com/book/51044/chapter-abstract/420470626) | Scholarly context for recurrent plague, interpretations and limits of explaining its end. The accessible chapter abstracts support the context used here. |
| H15 | Museum of the Home, *A Hall in 1630*. [Reconstructed room](https://museumofthehome.org.uk/whats-on/rooms-through-time/a-hall-in-1630/) · London Museum, [Hollar’s etchings of fashion & fire](https://www.londonmuseum.org.uk/collections/london-stories/wenceslaus-hollars-etchings-fashion-fire/) | Forms of furniture, clothing, pre-Fire city and print texture. The reconstructed hall represents a different household and an earlier date. Adapt modest materials and proportions. |
| H16 | John Dunstall, 1666 plague broadsheet, discussed by London Museum. [Broadsheet and context](https://www.londonmuseum.org.uk/collections/london-stories/the-great-plague-of-1665/) | Retrospective printed visual evidence of what the crisis looked like to a publisher. Use thin lines and restrained framing as art references. |

## 4. Historical Content-to-Gameplay Mapping

**Documented** refers to particulars supported by an identified source. **Interpretation** means a reading of the evidence. **Reconstruction** covers the invented Wards, their dialogue, their objects, transactions and outcomes.

| Historical fact or interpretation | Game representation | Player interaction | Historical lesson |
|---|---|---|---|
| City officials assigned a day and night watch, marked doors, and controlled access. | E01 and the title image show a reconstructed closure. [H01, H03] | Hear the lock and decide what to ask the watchman. | One official can be both an enforcer and a route to assistance. |
| The orders called for necessities at household expense if able or at common charge if unable. | E01 describes that duty. The optional parish follow-up in Turn 5 brings reassurance. The trip separately addresses the pressure to find more food. [H01] | Ask the parish to check on the household, or send word about work. | The official policy included a public obligation. The player sees one way a household could ask officials for help. |
| Some people used strong smells against what they believed was dangerous air. | E02 and E07 let Margaret use her household’s one dose of vinegar for reassurance. [H03, H09] | Spend an existing item on comfort now, or save it. | A conviction could shape behaviour. An improvement in comfort alone says little about disease. |
| A household’s spending, earning capacity and human contacts shaped its options. | E03, E05 and E08 use a neighbour’s request, news of departures and a future work prospect. [H06, H07, H13] | Give from limited stock, afford a messenger or set aside time to work. | Different means and relationships give families different room to act. |
| The City’s watch clause set four weeks after everyone was well. | E04 records the initial count. E08 and the final scene distinguish clearance from a renewed wait. [H01, H05] | Keep rationing between the easing of fever and the opening of the door. | Medical observation and legal permission have different timelines. |
| The Bills of Mortality counted reported causes. | E07 has Pike read the selected September figures. Margaret records them. [H04, H08] | Read the displayed figures and decide whether to spend a comfort or writing aid. | The bill measures reported deaths for its area and dates. Its categories can be uncertain. |
| Historical actors occupied different social and legal roles. | Pike, the examiner, parish clerks, searchers and the court have distinct responsibilities in the cards and debrief. [H01, H04, H06] | Hear different kinds of information from one doorway. | Authority to mark a house, report a death and print an aggregate count belongs to different people. |
| Restrictions had effects within families and after release. | The per-person ration and Weariness system compresses different needs. Final financial and work conditions are separate from release. [H01, H06, H07] | Prioritise different people over forty days and review the record. | A public rule can shift burdens onto particular people without changing the rule itself. |
| Leaving a shut house drew an official response, and new suspected illness was reportable. | X05–X08 and two branch endings. Documented rule, fictional trip and household outcome. [H01, H13] | Stay inside or risk one trip, then hear the result and see any change to clearance. | Risk to the household and the prospect of additional confinement shape the same decision. |

## 5. Complete Game Design and Gameplay Mechanics

### 5.1 Turn loop

**Start Game → Intro → Turn 1.** Eight turns cover five days each. A turn begins in the illustrated room after any dated effects. Opening the mending ledger presents the dated entry and core encounter. The same book carries ration assignment and the turn’s close. In Turn 5 the trip choice appears after E05 and before rations. Looking around, checking supplies and browsing past entries take zero game time.

```mermaid
flowchart TD
    A["Turn opens"] --> B["Resolve dated follow-up and encounter"]
    B --> C{"Turn 5?"}
    C -->|Yes| D["Choose whether Thomas leaves"]
    C -->|Other turn| E["Assign rations and review changes"]
    D --> E
    E --> F{"Day 40 closed?"}
    F -->|No| A
    F -->|Yes| G["Show household outcome"]
```

### 5.2 Starting stock and item uses

There are six known stock entries from the start. Counts compress several days of household use. Depleted items stay visible. The one expedition return is the only action that can add Food. The five other counts can stay the same or decrease.

| ID | Entry and start | Use |
|---|---|---|
| IT01 | Food · 18 portions | One per person fed per turn. Joan can receive one. A provision-carrying return can add 3, once. Legal range 0–21. |
| IT02 | Coin · 2 units | A gift or fee for a message costs one. Both left can qualify as a working reserve. Never increases. |
| IT03 | Lamp oil · 1 use | Recurring options E05.A, E06.C and E07.A share one use. |
| IT04 | Vinegar · 1 use | E02.A or E07.B can use it for reassurance. |
| IT05 | Wool blanket · 1 | Reusable, E06.A/B. |
| IT06 | Mending kit · 1 | Reusable, E08.A when work is available. |

### 5.3 State and resolution

| ID | State | Implementation rule |
|---|---|---|
| M01 | Stock | Starts at §5.2 values. Commit costs and the optional +3 Food exactly once. Revalidate action eligibility before committing. |
| M02 | Weariness | Three independent 0–8 values, starting Margaret 1, Thomas 3, Nell 1. Clamp after each transaction. 0–2 Managing, 3–5 Tired, 6–7 Worn down, 8 Exhausted. Represents accumulated hunger, fatigue and distress. Symptoms and death are story states. |
| M03 | Parish follow-up requested | E01.A triggers F05 once on Turn 5 entry, Margaret −2 Weariness. |
| M04 | Word sent to baker | E01.B may unlock E08.A on the baseline clearance route. |
| M05 | Joan helped | E03.A or B triggers F06 once on Turn 6 entry, Nell −2 Weariness. |
| M06 | Work booked | E08.A sets it. No payment during the watch. |
| M07 | Needed help | The first close at 8 for a present living person creates a permanent dated ledger note. If a later close is also 8, show the current condition again, without a duplicate first-help entry. Recovery can improve the ending. |
| M08 | Record | Record committed event choices, follow-ups, trip choices, observed trip outcomes, ration results and first-help notes. Store actual effects and dates. |
| M09 | Progress and selection | Turn, phase and transient ration picks. Pause preserves the active card and picks. |
| M10 | Thomas’s presence and illness | Presence is Home, Away or Deceased. Separate symptom labels follow §5.5 and §7. He starts Home. |
| M11 | Trip and clearance | Starts Unoffered. After X05 store Stayed or a locked result. Run records expose only observed effects. With renewed suspected illness or death, set Clearance held and suppress the baseline opening. |

**Transaction order.** On turn entry resolve the trip beat due that day (X06, X07 or X08), then an eligible F05/F06, then show the room and make those observed changes available in the dated entry. Use a unique key for each beat. After each eligible event choice show the reaction and actual effects. E04 and the illness/death variants of E08 are reading-only. After E05 closes, X05 is mandatory to answer. For all other turns proceed to the ration card after resolving the encounter. After ration commit show the turn close, then move forward. The Turn 8 close offers **See the morning after**, which evaluates the ending on 29 October.

### 5.4 Assigning rations

Food is assigned to present living household members. Everyone keeps a roster row for context.

| Ration state | Food change | Weariness and display |
|---|---|---|
| Present and served | −1 Food for that person | −1 Weariness, display Served. |
| Present and unserved | 0 | +2 Weariness, display Unserved. |
| Thomas away on Turn 5 | 0 | No ration effects. Display “Away · ration unavailable.” Travel cost covers his condition for this interval. |
| Thomas deceased, fatal Turn 8 | 0 | No ration effects or Weariness number. Display Deceased. |
| No Food | 0 | All present living members count as unserved. Use **Close turn with no food left**. |

Start with everyone unselected. **Serve everyone here** selects all eligible people if enough Food remains. **Clear selection** resets picks. At zero picks with food available, show **Save all food and close turn**. With at least one pick show **Serve selected portions**. Disabled rows explain absence or insufficient stock. Show projected Weariness before confirmation. A first close at 8 shows “{Name} needs help getting up.” A later close at 8 shows “{Name} still needs help getting up.” Badge reads “Needed help during the watch,” even after recovery.

### 5.5 The single supply trip

**X05 opens on Day 21, 9 October, after E05.** Thomas can go if he is home, his first symptoms have passed and his current Weariness is at most 5. Margaret remains the viewpoint and Nell stays with her. Stay is always available. Leaving immediately gives Thomas +2 Weariness and sets him Away until the start of Turn 6. The trip itself happens offscreen. In particular, only Margaret and Nell can be fed at Turn 5 close. There is no second trip.

**Randomness.** Roll once on an accepted Send action, using a run-local uniform integer 1–100 and the bands below. Keep the result private until its dated consequences play. Inspecting, pausing, reopening the UI or advancing cannot resample it. The game’s own numbers are visible before the choice and are invented for balance. Stay takes no draw. The two illness outcomes share the same initial observation until the fever returns and its course plays out.

| Roll | Preview before sending | Day 26 · 14 Oct · Turn 6 | Day 31 · 19 Oct · Turn 7 | Day 36 · 24 Oct · Turn 8 |
|---|---|---|---|---|
| 1–55 | 55% · Food and no further incident | Thomas returns, +3 Food. | Baseline. | Baseline. |
| 56–80 | 25% · Caught and brought home empty-handed | Parish officers bring Thomas back. No Food. Thomas +2 additional Weariness. | Baseline. | Baseline clearance conversation. |
| 81–95 | 15% · Food, followed by suspected plague and survival | Thomas returns, +3 Food. | New fever. Pike reports it to the examiner. Thomas +2 Weariness. Clearance held. | He is still in bed. He is alive on Day 41, and clearance remains pending. |
| 96–100 | 5% · Food, followed by suspected plague and death | Thomas returns, +3 Food. | Same new fever report and +2 Weariness. Clearance held. | Thomas’s death is reported offscreen. Change presence to Deceased before E08 and rations. |

On every return set Thomas Home. Pending illness stays hidden at Day 26 and both illness outcomes receive the same X07. A caught return is a complete official consequence for that branch, with the incident recorded and baseline clearance still possible. No play action equates high Weariness with infection, or certifies that the trip caused the renewed illness. The household sees symptoms and a period judgement. Treatments, food and comfort still change Weariness on illness routes, while the survival outcome follows the trip result.

### 5.6 Ending conditions

First matching row wins after Turn 8 rations. The playable record ends on 29 October in every route.

| Order | Ending | Condition | What the final scene shows |
|---:|---|---|---|
| 1 | END05 · One Less at the Table | Thomas has died | Family bereaved, original release withdrawn, door remains shut. |
| 2 | END04 · Still Under Watch | Clearance held and Thomas alive | The family is still confined while Thomas is ill or recovering. |
| 3 | END03 · We Needed Help | Any living person closes Turn 8 at 8 Weariness | Baseline clearance. Someone still needs assistance and the household cannot return to ordinary work that morning. |
| 4 | END01 · Enough to Begin | Everyone at Weariness ≤3 and either Coin = 2 or Work booked | Baseline clearance. The household has the strength and a route back to work. |
| 5 | END02 · At the Threshold | Otherwise | Baseline clearance. The household still faces fatigue or insufficient means. |

Earlier exhaustion remains in the record and can coexist with a better ending after recovery. The examiner’s decision follows the story’s illness events. High Weariness changes the ability to act and the outcome after release.

## 6. Level-by-Level Design

### 6.1 Full-screen room and five inspection stations

The modest house fills the 1280 × 720 layout with a 320 × 180 pixel-art layer. Margaret is by the worktable, Nell is near the cupboard, and Thomas is in the bed space near the door unless he is Away or Deceased. The room is a fixed frontal stage with shallow perspective. Look at the family and supplies before opening the book. Use the closed ledger on the worktable or the persistent **Open today’s ledger** button to enter the same current page. Date, available action, notes and pause sit at the edges. Item labels and status details appear on deliberate interaction; the lasting visual weight is the room itself.

The screen rectangles below use logical pixels, x / y / width / height. Set visual hit regions and markers using native controls. Inactive stations open details. An active station opens the appropriate dated ledger page. If the cupboard is the active relevant station during rations, it opens the ration page.

| Station | Screen rectangle | In-room cues and behaviour |
|---|---|---|
| ST01 Door | (1068, 184, 208, 412) | Iron latch, rough plank face, faint light seam. A small **Read at the door** label appears when it is the current encounter. Otherwise inspect closure text. |
| ST02 Cupboard | (120, 220, 200, 392) | Open when viewed. Bare shelf, bottle, lamp and the food sack/cloth. Pin **Check supplies** near its lower edge. Inspect all six actual entries. |
| ST03 Bed | (788, 352, 280, 208) | Thomas’s cutout, bed frame, bowl and blanket. Inspect the sickbed or an active bedside event. |
| ST04 Window | (688, 116, 232, 196) | Small leaded casement, opposite shutter or roof edge. Inspect the quiet lane or open E05. |
| ST05 Worktable | (580, 460, 128, 80) | Dark mending table with a clearly readable closed ledger silhouette. Keep the **Open ledger** label on or just below the book. Opens the current stage, including after the player returns from a pause or inspection. |

The person detail controls sit by the three figures. Give Thomas’s empty bed a visible **Away** or **Deceased** label when applicable. Stage labels, person controls and active keyboard focus are screen-space overlays with high contrast. Generated backgrounds carry no labels. The clickable rectangles do not shift between turns. The ledger overlays the room from the left while the door and bed remain visible on the right. See §12 for the ledger’s exact placement and focus rules.

### 6.2 Eight-turn sequence

Each turn first reveals the room. Focus starts on **Open today’s ledger**. The room’s stations, the people and the ledger can be reached by keyboard. Each row specifies turn location within the room, objective, obstacle and historical beat. All eight turns end with the same ration workflow. Day ranges are inclusive.

| Turn | Dates and opening line | Encounter, station and characters | Player problem and historical beat |
|---:|---|---|---|
| 1 · Turn of the Key | Days 1–5 · 19–23 Sep. “The key turns before you have put the bread away.” | E01, ST01. Pike and Margaret. | Ask for a parish follow-up or for word to be sent to the baker. First ration tutorial. One guard enforces and also carries requests. |
| 2 · A Sharp Smell | Days 6–10 · 24–28 Sep. “Nell tries to make two jobs out of counting the bowls.” | E02, ST03. Nell and Thomas. | Use the household’s vinegar or spend time and energy to help. Understand fear of unhealthy air and the limits of a witnessed improvement. |
| 3 · Across the Boards | Days 11–15 · 29 Sep–3 Oct. “Someone knocks softly, as if another door ought to open first.” | E03, ST01. Joan. | Share Food or Coin, or conserve both. Informal help is constrained by your own stock. The last observed sign of Thomas’s first fever falls on 30 Sep during this turn. |
| 4 · Four Weeks More | Days 16–20 · 4–8 Oct. “Thomas asks for his shirt. You can still hear the guard’s feet.” | E04, ST03. Thomas, Pike and Margaret. | Listen to the clearance calculation, then ration as before. How people feel and when they can leave are separate. |
| 5 · An Empty Lane | Days 21–25 · 9–13 Oct. “There is a rut where the carts used to turn.” | E05, ST04. Margaret and Nell. Pike speaks in the entry follow-up if requested. | Consider the court’s departure and the family's limited lodging options. Spend oil, coin or energy on Nell, or conserve. Before rations, X05 asks whether Thomas should go out for food. If sent, only Margaret and Nell can eat from the pantry this turn. |
| 6 · The Cold Between Them | Days 26–30 · 14–18 Oct. “The floor takes the warmth from the room before dusk.” | E06, ST03. Margaret, Thomas and Nell. X06 reveals the trip return first. Joan then speaks if helped. | Warm Thomas, warm Nell or spend oil to keep them company. An existing object meets more than one person’s need. |
| 7 · The Weekly Bill | Days 31–35 · 19–23 Oct. “Pike calls you over to hear something he has been reading.” | E07, ST01. Pike, Nell and Margaret. X07 first reports new fever on the two illness paths. | Learn the September counts. Spend oil to finish your notes, use saved vinegar to settle Nell, or close the book. Printed categories leave uncertainty. |
| 8 · The Last Watch | Days 36–40 · 24–28 Oct. “The street is still there. You try to remember what you did first on a working morning.” | E08, ST01. Pike and Margaret. X08 first reveals a death on the fatal route. | On baseline clearance prepare the kit or rest. If clearance is held, hear Pike’s account instead. Plan the last five days of food for those present and alive. |
| Outcome and debrief | Morning of 29 Oct. Same room. | Baseline routes show the bolt and doorway light. On illness or death branches the door remains shut. | Read who survived, whether the family is released, and what condition they are in. |

**Title and intro.** The menu has a quiet shot of a marked exterior door. The intro shows the house and its six entries before the first turn. Press **Begin the watch** after reading. **Back** returns to title. The opening line and any observed turn effects appear at the top of the first ledger page. After Turn 1’s first encounter, the ration page supplies its one-time tutorial. The player can consult the same rules from help at any later allocation.

## 7. Characters, Narrative, Dialogue, and Events

### 7.1 Cast

Every speaking character is fictional. Charles II and historical institutions are discussed. The examiner, baker and night watchman remain offscreen and have no speaking lines of their own. Write speaker names on every line. Use sparse contemporary English and period vocabulary that is clear from context.

| ID | Character | Motivation, role and relationships | Visual and performance direction |
|---|---|---|---|
| CH01 | Margaret Ward, 34 | The player’s viewpoint. Paid mending usually brings in coin. Wants everyone to eat and to have a livelihood when the door opens. Listens closely to the watchman but asks him to act. Wife to Thomas and mother to Nell. | Linen coif, russet wool bodice, faded indigo skirt, plain apron. Upright by the worktable. Measured, practical speech. |
| CH02 | Thomas Ward, 36 | Margaret’s husband and Nell’s father. Helps with the work. Frustrated when he cannot contribute. His first fever eases on the scripted date. He can be sent to look for food, and a later illness can change his fate. | Cropped hair, plain linen shirt, wool blanket. Reclines by bed, optional second pose. Speaks more clearly as the fever passes. |
| CH03 | Eleanor “Nell” Ward, 11 | Notices whose bowl is missing. Counts portions and asks about a number she cannot picture. Believes adults may know more than they say. | Faded olive wool and plain cap, seated with folded scrap. Direct and curious. |
| CH04 | Elias Pike, 45 | Day watchman, answerable to a constable. Carries orders and can relay a request. Takes his duties seriously, with limited time and discretion. | Portrait only, slate-brown coat, worn felt hat, short beard. Plain delivery through the door. |
| CH05 | Joan Bell, 38 | Neighbour and laundress. Lost customers after closures, seeks a small gift and can spare time to comfort Nell later. | Portrait only, linen cap and faded ochre shawl. Speaks softly so the lane need not hear the request. |
| CH06 | Parish examiner | Fictional officeholder acting under documented duties. Pike reports what the examiner determines. | Offscreen, no asset. |
| CH07 | Baker near Cheapside | Fictional employer and customer who may commission work when the Ward household is released. Pike relays his terms. | Offscreen, no asset. |

**Intro copy**

> City of London, 19 September 1665. You are Margaret Ward. You live near Cheapside with Thomas and your daughter Nell. Thomas has a fever. The parish examiner suspects plague. A watchman has locked the door.
>
> The three of you have eighteen portions and a few things already in the house. Each turn covers five days. Answer what comes to the door or happens inside. Then decide who eats.
>
> **Content note.** Illness, confinement, hunger, severe exhaustion and a possible offscreen death of a family member.

Show inventory quantities under the intro and use **Begin the watch** and **Back**. First ration tutorial reads “Select up to one portion per person. A served person eases by 1 Weariness. An unserved person gains 2. At 8, they need help. You have fewer portions than places at the table.”

**Inspection copy**

| Station or panel | Exact recurring content |
|---|---|
| Door | “Pike keeps the key. He says a red cross and a printed plea face the street.” |
| Cupboard | “You know what you have.” Show the six entries and their current descriptions from §5. |
| Bed through Turn 3 | “The fever is still on your mind.” Thomas’s symptom label reads **Fever reported**. |
| Bed from Turn 4 on the baseline timeline | “His visible signs passed on 30 September. The examiner counts 1–28 October as the rest of the watch.” Thomas’s symptom label reads **Visible signs passed**. |
| Bed during trip and illness | While Thomas is Away, “His bed is empty. You keep looking at the door.” From X07, “Thomas has a new fever. Pike has told the examiner.” After death, “The bed is empty again.” These lines replace the baseline bed inspection. |
| Window | “One roof, a strip of sky, and whatever noise reaches the glass.” |
| Table | “Customers’ names used to fill this book.” Opens the current ledger page. In Past entries, use “You have not entered an encounter or a ration yet.” when the record is empty. |
| Person detail | Show name, current Weariness, condition band, Needed help marker if relevant and last ration served or unserved once a turn has closed. Thomas also shows his symptom note. While Away, show “Away” and current Weariness. On death, show “Deceased” in place of the meter, symptom note and ration history for the current turn. |

### 7.2 Encounters and follow-ups

Times are turn-opening dates. Eight E events and the single X05 decision card form the core run. F05/F06 and the dated X follow-up beats appear above the core encounter on the first dated page, with actual effects and a corresponding entry in Past entries. Only an accepted trip draws a random result. The listed choice text, reactions, costs and eligibility are implementation copy. Weariness changes target the named person.

#### E01 · Turn of the Key · 19 September · ST01

Cue **[A key turns outside.]** Gloss **Parish · Local district and its officers.**

> **Pike:** “The examiner has put this house under watch. I keep the day. Another man takes the night.”
>
> **Margaret:** “If we go short, whom shall I ask?”
>
> **Pike:** “Ask at the door. I am charged to see to what you need. Those who can pay are to pay, and those who cannot may ask the parish. I can carry a word before the next round. What would you have me say?”

| Choice | Exact preview and outcome | Reaction |
|---|---|---|
| A · Ask for a parish follow-up | Set Parish follow-up requested. Preview “Pike will report back in Turn 5.” On Turn 5 entry, Margaret −2 Weariness. | Pike says, “I’ll tell the parish that this household is concerned about the wait.” |
| B · Send word to the baker | Set Word sent to baker. Preview “Opens a possible mending order before release.” | Pike says, “I’ll tell him you’re still taking work for when the watch is over.” |

Both are always available. The choice determines which message Pike carries in this story. The game’s fixed stock is described in the intro and debrief. **Historical basis** [H01]. Day and night watches and provision duties are prescribed. The exact messages are invented.

#### E02 · A Sharp Smell · 24 September · ST03

Cue **[Cloth shifts on the bed.]**

> **Nell:** “Joan says sharp smells drive bad air away. Shall I fetch our vinegar?”
>
> **Thomas:** “Come here a little first. The room sounds bigger when you’re at the other end.”

| Choice | Effect | Reaction |
|---|---|---|
| A · Use the vinegar to reassure Nell | Requires 1 Vinegar, spends it. Nell −2 Weariness. | Margaret says, “The sharp smell gives her something she can recognise.” |
| B · Sit with Nell | Always. Margaret +1 and Nell −1 Weariness. | Margaret says, “I count the folds of the sheet with her until she grows quiet.” |
| C · Keep the vinegar and rest | Always. No change. | Margaret says, “I tell her we have enough to do today without opening the bottle.” |

Persistent note under choices. “Comfort affects Weariness. Thomas’s first fever follows its own course.” Keep unused vinegar available for E07.B. **Historical basis** [H03, H09].

#### E03 · Across the Boards · 29 September · ST01

Cue **[Two soft knocks.]**

> **Joan:** “There is no washing from the house down the lane since they shut it. I’ve little to put in the pot. Pike says he’ll pass along anything you can spare.”

| Choice | Effect | Reaction |
|---|---|---|
| A · Send one food portion | Requires 1 Food, spends it. Set Joan helped. | Joan says, “That will help tonight. If I can spare the time, I’ll come and talk to Nell.” |
| B · Send one coin | Requires 1 Coin, spends it. Set Joan helped. | Joan says, “I know where I might still buy a little. Tell Nell I’ll come if I can.” |
| C · Keep the household’s supplies | Always. No change. | Joan says, “I know. The lane is full of people counting what they’ve got.” |

A and B preview “Joan may come back to talk with Nell.” She does so on Turn 6 in both choices. The same guarded handover is implied for either gift, without item transfer animation. **Historical basis** [H01, H13].

#### E04 · Four Weeks More · 4 October · ST03

Cue **[Pike calls through the boards.]** Read-only, with **Continue**.

> **Thomas:** “The fever has gone. Is the watch finished?”
>
> **Pike:** “The examiner counts the last visible sign on the thirtieth of September. The watch counts four weeks from the first of October.”
>
> **Margaret:** “Then the twenty-eighth is the last day in the book. I’ll keep counting.”

Evidence line “Last observed sign · 30 September. Remaining watch · 1–28 October.” Ledger label “Recorded four weeks of watch.” This note is already visible on Thomas’s card at Turn 4 entry. **Historical basis** [H01, H05].

#### F05 · Parish follow-up · Turn 5 entry

Show only if E01.A was chosen. **Pike:** “The parish has heard your concern. I can put you down for another enquiry if you need it.” Margaret −2 Weariness. Record under “The parish heard our request.” At the cap floor, the spoken line and record still appear once. The reassurance and response are invented. No new item is delivered.

#### E05 · An Empty Lane · 9 October · ST04

Cue **[Wheels pass without stopping.]**

> **Nell:** “Joan says the King left London. Could we have done that?”
>
> **Margaret:** “Before they locked the door I thought of my cousin. She has one room and six at her table. I could have asked her. I couldn’t have found us another house.”

| Choice | Effect | Reaction |
|---|---|---|
| A · Burn the oil and sit together | Requires 1 Lamp oil, spends it. Nell −2 Weariness. | Nell says, “Can we keep it lit a little longer?” |
| B · Pay to send your cousin a word | Requires 1 Coin, spends it. Nell −2 Weariness. | Margaret says, “Pike knows a messenger. We can at least tell her we are still here.” |
| C · Put your work aside and listen | Always. Margaret +1 and Nell −1 Weariness. | Margaret says, “Nell tells me how she used to recognise each cart by its wheels.” |
| D · Save your supplies and energy | Always. No change. | Margaret says, “We sit where the light lasts longest.” |

For B the act of sending reassurance is enough for the effect. No response or item later arrives. **Historical basis** [H06, H07].

#### X05 · A Chance for Food · 9 October · after E05

Read this in the room. Do not show a route out or a way to evade the watch.

> **Thomas:** “I can stand again. There may be someone who can spare food. I could go and ask.”
>
> **Margaret:** “If the officers find you, they’ll bring you back. And I don’t know what you might bring home besides bread.”

| Choice | Effect | Reaction |
|---|---|---|
| X05.A · Keep Thomas inside | Always available. Set Stayed and make no draw. | Margaret says, “You stay. We’ll count what we have.” |
| X05.B · Send Thomas to look for food | Requires Thomas home, first fever passed, and Weariness ≤5. Show all four odds in §5.5. Thomas +2 Weariness and Away until Day 26. | Margaret says, “He means to be back by the fourteenth. I set his bowl aside.” |

Eligibility message “Thomas needs Weariness 5 or below to go.” If the other predicates are false, use “Thomas must be home and past his first fever.” Keep the odds visible for comparison even if the option is unavailable. On the Turn 5 close when sent, show “Thomas is still outside. You will learn what happened next turn.” The supplies and encounter are fictional. The 1665 return order is documented. [H01]

#### X06 · The Return · 14 October · Turn 6 entry

Execute only if Thomas left. Restore Home before preparing the room and dated ledger entry. Use one of the two visible lines below and show its actual effect.

- **Returns with food, including both future illness routes.** Thomas says, “I managed to get a bundle of provisions. Put them away before you serve anything.” Log “Thomas returned with food.” +3 Food. He is home. His initial symptom label still reads “First fever passed.”
- **Caught.** Pike says, “The parish officers found him. They brought him back before dawn. There’s no parcel. I’ll have to report where he was.” Log “Thomas was caught and brought home.” +2 Thomas Weariness. No Food. His initial symptom label still reads “First fever passed.”

Play the existing SFX02 softly once and caption “[A knock at the door.]” for either return. On the cleared route, the next appearance of Pike can be ordinary. On the caught route, the existing E08 release date is still possible. The historical orders required returning escaped persons and allowed further local penalty. The particular response here is fiction. [H01, H13]

#### F06 · Joan calls back · Turn 6 entry

Show only if E03.A or E03.B was chosen. **Joan:** “Nell, I have a little while. Tell me what you used to see from the window.” Nell −2 Weariness. Record under “Joan returned to talk with Nell.” Her visit is an example of help in the form of time and attention.

#### E06 · The Cold Between Them · 14 October · ST03

Cue **[A blanket drags across the boards.]**

> **Thomas:** “Leave the blanket with the child. I can manage a little longer.”
>
> **Nell:** “You said that last time.”

| Choice | Effect | Reaction |
|---|---|---|
| A · Put the blanket over Thomas | Requires Wool blanket. Reuse it. Thomas −2, Nell +1 Weariness. | Thomas says, “Give me a while. Then we’ll shift it back.” |
| B · Leave the blanket with Nell | Requires Wool blanket. Reuse it. Nell −2, Thomas +1 Weariness. | Nell says, “I can fold my feet under it.” |
| C · Spend the oil and keep them company | Requires 1 Lamp oil, spends it. Thomas −1 and Nell −1 Weariness. | Margaret says, “We sit close to the light and talk until they settle.” |

A and B remain available on every valid run. These are plausible household trade-offs. They are original scenes, with abstract effects on distress and fatigue.

#### X07 · Fever Again · 19 October · Turn 7 entry

Use for either illness result. Thomas says, “I was warm before dawn. I thought it was the blanket.” Pike says, “I’ve sent word to the examiner. You will have to wait for his judgement before that door can open.” Ledger “New fever reported. Clearance held.” Thomas +2 Weariness. Symptom label “New fever · suspected plague.” E07 still opens and the weekly bill remains available. Pike has a duty to refer suspected illness in this reconstruction. The relationship between the trip and the fever is left uncertain to the historical characters. [H01, H04]

#### E07 · The Weekly Bill · 19 October · ST01

Cue **[Pike calls from the door.]**

> **Pike:** “There was a bill from the worst week in September. Plague, seven thousand one hundred and sixty-five. Spotted fever, a hundred and one.”
>
> **Nell:** “How could they know which it was?”
>
> **Margaret:** “People called searchers judged the likely cause. The parish clerks made up the lists from what they were told.”

**Required visible panel**

- “London Bills of Mortality · 19–26 September 1665”
- “Deaths listed as plague · 7,165”
- “Deaths listed as spotted fever · 101”
- “Selected figures in modern wording · London Museum 42.39/143a”

| Choice | Effect | Reaction |
|---|---|---|
| A · Use the lamp and finish the account | Requires 1 Lamp oil, spends it. Margaret −2 Weariness. | Margaret says, “I can read the count again when I need to. I can stop repeating it to myself.” |
| B · Use the vinegar to comfort Nell | Requires 1 Vinegar, spends it. Nell −2 Weariness. | Nell says, “I know that smell. Stay a little longer.” |
| C · Close the account for the night | Always. No change. | Margaret says, “I have the two numbers. We can put them down for tonight.” |

Record the figures regardless of choice. In the ledger this entry shows the exact evidence panel beneath the reaction. Pike reads the bill from outside. It is an older report and does not become inventory. **Historical basis** [H01, H04].

#### X08 · An Empty Bed · 24 October · Turn 8 entry

Use on the fatal path only. Margaret says, “Thomas died in the night. Pike has gone to tell the parish.” Ledger “Thomas died after a new illness was reported as suspected plague.” Set Deceased. Remove his cutout and disable his ration row. There is no death animation, visible body or disease-specific diagnosis. Record a separate closure status, which stays held. Historical basis for the distinction between observation and reported cause is H01 and H04.

#### E08 · The Last Watch · 24 October · ST01

If clearance is held, use one read-only version with **Continue**. There is no work offer this turn.

- **Thomas alive.** Pike says, “The examiner cannot clear the house on the date we counted. He will review Thomas’s condition again.” Ledger “The first release date is withdrawn.”
- **Thomas deceased.** Pike says, “The parish has been told. The examiner has given no word to open the house.” Ledger “The household remains under watch after Thomas’s death.”

Otherwise play the baseline E08 below. Cue **[A key scrapes softly against the door.]**

> **Pike:** “The examiner expects the last counted day to be the twenty-eighth. I’ll bring the key the morning after.”

If Word sent to baker is true, add Pike’s line “The baker has two aprons. He’ll bring them after release if you can start when the door opens.” Otherwise add “The baker still has his shop. I haven’t asked him for a place on his list.”

| Choice | Effect | Reaction |
|---|---|---|
| A · Ready the kit and accept the order | Requires Word sent to baker, Mending kit and Margaret below 8 Weariness. Reuse the kit. Margaret +2 Weariness, set Work booked. At 8, explain “Margaret is too exhausted to prepare the work.” | Margaret says, “Tell him I’ll be ready. I’ll set the needles and thread out before tonight.” |
| B · Leave the work until after the watch | Always. Margaret −1 Weariness. | Margaret says, “There are five days left. I’ll give us these five first.” |

The advance commitment is made now. No aprons or pay arrive before release. **Historical basis** [H01, H07]. The four-week watch clause is documented. The timing of this fictional release and the work order are reconstructed.

### 7.3 Morning after Day 40, ending scripts and debrief

**Common date.** “29 October 1665 · Morning after Day 40.” END01–03 use **[The bolt slides back.]** and Pike’s line “The examiner has cleared this house. The watch is done.” Use release lighting. END04–05 use **[The street is quiet.]** and Pike’s line “I have no order to open the door.” Leave the seam dark. On all routes display the selected title, paragraph and frozen results.

| Ending | Exact paragraph |
|---|---|
| END01 · Enough to Begin | “The light lies across the boards. Thomas stands by the threshold and Nell stacks the bowls. You put the mending kit where you can reach it. There is enough strength and enough of a beginning to work again.” |
| END02 · At the Threshold | “The door is open. You have a list of what the house needs and a list of what you can do. They do not quite meet. Nell asks whether the market will sound the same. You tell her you will go and listen.” |
| END03 · We Needed Help | “The door opens. Someone still cannot rise unaided. The street can wait while you work out who will help you through the next day.” |
| END04 · Still Under Watch | “Thomas calls from the bed and you go to him. You had set aside this morning to open the door. The examiner will need to decide again when the watch can end.” |
| END05 · One Less at the Table | “You reach for three bowls. Nell puts one back. Outside, the watch goes on. You take the two bowls to the table and sit with her.” |

Show remaining stock, each person’s current state (including Deceased if relevant), dated historical help markers and the observed trip results. Show any parish follow-up, Joan’s visit, mending order or saved reserve according to its flags. END03 names who still needs assistance. END04–05 display “Clearance pending” and no release date beyond the displayed record.

**Historical notes 1 · Your household**

- “You served {M} portions to Margaret, {T} to Thomas and {N} to Nell.” Count committed rations only.
- Show the observed trip outcome if taken. If stayed, “Thomas stayed inside. You divided the food you already had.”
- “The 1665 City orders charged watchmen with keeping houses shut and attending to necessities. They provided for common expense where a household could not pay, and for bringing back people who had left an infected house.” [H01]
- “Why did you choose to feed one person before another? When, if ever, did leaving seem worth the risk?” [H01, H06, H07]

**Historical notes 2 · Where the story comes from**

- **Evidence.** “The 1665 City order called for four weeks after everyone in the house was well. In the baseline story that adds twenty-eight days to twelve initial days. A renewed suspected case leaves the date undecided in this game. A separate 1666 Crown proclamation contained its own forty-day provision.” [H01, H05]
- **Interpretation and uncertainty.** “In the 19–26 September bill, 7,165 deaths were listed as plague and 101 as spotted fever. These were reported categories. A later fever in the game is a suspected case, and Thomas’s fictional story supplies no proof of where it began.” [H04, H09]
- **Reconstruction.** “This family, the trip and its odds are invented. Decisions about food and comfort affect Weariness. Real households could seek necessities and had different experiences of confinement.” [H01, H06, H07, H13]
- **Glossary.** “Parish · Local district and its officers. Watchman · Guard who also attended to necessities. Examiner · Officer who investigated suspected sickness. Searcher · In these orders, a woman appointed to assess the likely cause of a death. Mortality bill · Printed tally of deaths by reported cause.”

**Sources and credits.** H01–H16 link to readable author, date, title and URL cards. List Robot Gentleman’s *60 Seconds!* with the links in §1, team names, fictionalisation, AI-assisted materials, media licences and actual borrowed files. Source entries are readable and copyable offline.

## 8. Visual and Art Direction

### 8.1 Inspiration and identity

The two attached *60 Seconds!* references establish the scale and flow of the room and book: a shelter scene fills the screen, then a large, physical-feeling record comes forward without losing the sense that the player is in that room. Let the player notice faces, a nearly empty shelf and a shut door before meeting the written choice. Reinterpret the book as Margaret’s reused **mending ledger**. It once held customers’ accounts. Now its ruling holds dates, names, rations and entries about the watch.

Design an original flattened two-leaf spread offset to the left, with two balanced leaves and a central stitched spine. The left leaf holds the account and household statuses. The right leaf holds Margaret’s encounter and decisions. The book uses straight fore-edges, restrained stitch marks and thin ruled lines. Its page sequence uses written buttons in a footer. The closed ledger is a small brown cloth-and-leather object on a worktable. Room geometry, figures and item placements are specified in §6. Choose original furniture, page ornaments and letter forms. Omit the reference game’s curled vertical page, ribbon, projecting icon tabs, brush arrows, props and characters. Use the screenshots only in internal reference discussions.

### 8.2 Cartoon pixel-art rules

Use **low-resolution cartoon pixel art** for the room, figures, portraits, supplies, title artwork and ledger backing. The mood is sombre. Slightly larger heads, expressive eyebrows and carefully posed hands give the family personality. Adults are about 5½ heads tall standing, and Nell about 4½. Give Margaret a committed working posture, Thomas a slumped or reclined silhouette, and Nell a watchful face. Exaggerate shape and expression gently. Keep the period clothing and domestic props recognisable.

- Work on a **320 × 180 art grid**. An art pixel maps to a 4 × 4 block at 1280 × 720 and a 3 × 3 block at 960 × 540. Keep contours crisp and use nearby blocks of colour for light and shadow.
- Share roughly **18–24 colours** across the room, figures and book, with 2–3 tones per material. Use near-black coloured outlines on key silhouettes, heavier contour under feet and ledges, and occasional restrained dither in broad shadow. Keep faces and paper text zones clean.
- For the developer playtest, use the production room and title plates with their existing 33 and 32 opaque colours. Preserve the finer tones in the symmetrical ledger backing for legibility and continuity with the current art.
- Use a few strong pixel clusters for wood, plaster, cloth and stone. Form blocks should be readable from the back of the room. Preserve the storyboard’s gloomy contrast with isolated ember pixels and large cool shadow shapes. Do not use painterly brush strokes, texture noise, vector smoothing, film grain or soft gradients in the finished art.
- Build all captions, numbers, button labels and ledger paragraphs as native Godot text. Give the book and icons pixel edges. Keep typography full resolution.

### 8.3 A gloomy house during the plague

Use a fixed frontal stage with bold pixel silhouettes and large blocks of shadow. Suggest depth through the beams, worn floorboards, damp lime plaster and a window with an opposite closed shutter. Bodies remain readable against the wall. Frame the door and bed on the right so that Thomas’s absence, the door seam and sounds outside remain present while reading the ledger. A weak hearth against cold window light gives a place for the eye to rest. Warmth is local, around the paper, faces, and embers. The rest of the room falls into cool, dry shadow.

| Use | Colour | Direction |
|---|---|---|
| Main ink and deep framing | #1D1C20 | Beams, dark silhouettes, ink on paper. |
| Timber and shadow | #43332E | Worn browns within the house. |
| Window, wall and late air | #536377 and #777B82 | Muted blue-grey, especially in the upper room. |
| Main ledger paper | #E8D5B0 | Warm matte rag paper at a steady readable value. |
| Ledger ruling | #A28665 | Fine low-contrast lines outside paragraph blocks. |
| Room controls and captions | #EFE2CC on #27232A | Brighter text with opaque backing when placed over art. |
| Exterior mark and rare warning accent | #AA5048 | Retain text or an icon shape alongside any warning. The cross is painted on the outside. |
| Interactive focus | #F0BC75 on dark surfaces, #563825 on paper | Visible outlines over both palettes. Give focus a shape as well as a colour. |

**Cues across the watch.** T1 weak hearth with pale light under the door; T2 narrowed warm pool; T3 cool daylight on the sill; T4 grey early light at the bed; T5 flat overcast glass and an empty lane; T6 colder shadows and the return knock if due; T7 the coolest room palette while the household reads the bill; T8 low, steady light with the door line still narrow. END01–03 add a pale strip of dawn. END04–05 keep the seam closed and the room cool. These are quiet shifts of the existing art. At Food 1–5 the shelf may show a few portions. At zero the food overlay disappears. When Thomas is Away or Deceased the bed and bowl remain visible. His location and status use text on the related surfaces.

**Ambient direction.** Use quieter space between key, cloth, cart and knock cues. The closed opposite shutters, sparse traffic, recorded deaths and the watchman’s return make the ongoing epidemic felt. Optional quiet room tone already fits. If the team adds a distant bell, use one soft, offscreen accent on Turn 7 entry, captioned “[A bell sounds somewhere beyond the lane.]” It carries atmosphere and does not announce an outcome. No new gameplay information should depend on sound.

**Legibility and motion.** Use EB Garamond Semibold for headings, dates, and title cards; use Source Sans 3 Regular/Semibold for dialogue, body text, and controls. Use 32–40 px headings, 22 px body and buttons, and at least 18 px secondary labels at 1280 × 720. Large text raises body/buttons to 27 px and captions to 22 px. Essential content aims for 4.5:1 contrast. Keep paper and native controls at steady exposure when tinting the room. Bring the ledger forward with an approximately 180 ms opacity transition and a small vertical settle of at most 12 logical px. Snap art motion to 4-logical-pixel steps. Use an immediate transition with Reduce motion. [H15, H16]

## 9. Complete 2D Asset Inventory

Raster dimensions are native art export pixels. “Display” refers to the 1280 × 720 logical layout. Export art at the listed native dimensions, then enlarge it with nearest-neighbour filtering. **E** essential, **I** important, **O** optional. One layout and one room support every turn. Every essential purpose has a simple fallback in §10.

### 9.1 Room art, figures and structures

| ID | Name and purpose | Location | Qty | Dimensions | Format / transparency | Animation | Style | Priority |
|---|---|---|---:|---|---|---|---|---|
| BG01 | Cutaway with door, cupboard, window, table, bed, hearth, roof sliver and props | All turns, intro, ending | 1 | 320 × 180, display 1280 × 720 | PNG, opaque | Static | Gloomy cartoon pixels, cold shadows and scarce hearth light | E |
| BG02 | Marked exterior door and title backdrop | Main menu | 1 | 320 × 180 | PNG, opaque | Static | Matching cartoon pixels, dark left half | E |
| BG03 | Eight turn treatments and release light | Room | 9 modes | 1280 × 720 logical | Flat Godot scene tints and grid-aligned light shapes | 180 ms between states or instant | Stepped light blocks, no dynamic shaders | E |
| SPR01 | Margaret standing | Right of worktable | 1 | 30 × 55, display 120 × 220 | PNG, transparent | One pose | Head turned toward door | E |
| SPR02 | Thomas reclining | Bed | 1 | 44 × 28, display 176 × 112 | PNG, transparent | One pose | Head and blanket, no drawn bed frame | E |
| SPR03 | Nell seated on a plain stool | Near cupboard | 1 | 26 × 38, display 104 × 152 | PNG, transparent | One pose | Child with faded olive clothes | E |
| SPR04 | Thomas propped after recovery | Bed from Turn 4 | 1 | Same as SPR02 | PNG, transparent | One pose swap | Use for recovered state. Reuse SPR02 if fever returns. | O |
| POR01 | Margaret portrait | Person card, dialogue | 1 | 32 × 32, display 128 × 128 | PNG, opaque | Static | Head and shoulders, plain dark plaster | I |
| POR02 | Thomas portrait | Person card, dialogue | 1 | 32 × 32, display 128 × 128 | PNG, opaque | Static | Same crop and light | I |
| POR03 | Nell portrait | Person card, dialogue | 1 | 32 × 32, display 128 × 128 | PNG, opaque | Static | Same crop and light | I |
| POR04 | Pike portrait | Door encounters | 1 | 32 × 32, display 128 × 128 | PNG, opaque | Static | Grey-brown felt and wool | I |
| POR05 | Joan portrait | E03 and F06 | 1 | 32 × 32, display 128 × 128 | PNG, opaque | Static | Linen cap, faded ochre | I |
| AN01 | Low hearth flame | Hearth if enabled | 1 sheet | 64 × 16, 4 cells of 16 × 16 | PNG, transparent | Four frames, 6 fps, loop left to right | Muted amber and rust | O |

**Baked structure and props.** BG01 includes the door and latch, near-empty cupboard, bed frame and bowl, high casement, shutters opposite the lane and worktable with shears and cloth. Leave a clean space for the closed ledger sprite and an optional pantry overlay. On the production plate, place the closed ledger at logical (580, 460) and the optional food overlay at (164, 328). The stock view carries the exact amounts. Use top-left room anchors for Margaret (424, 396), Thomas (852, 376) and Nell (296, 456). Keep station bounds stable. While Thomas is Away or Deceased, hide his cutout. Use SPR02 if illness returns. The empty bed carries the branch at room scale.

### 9.2 Inventory, interface and evidence assets

| ID | Name and purpose | Location | Qty | Dimensions | Format / transparency | Animation | Style | Priority |
|---|---|---|---:|---|---|---|---|---|
| UI01 | Panel, button and indicator theme | All screens | 1 theme | Responsive, buttons ≥44 × 44 logical | Godot Theme, styled alpha | Native focus and selection | Quiet ledger rules and high contrast | E |
| UI02 | Six stock icons | Cupboard inspection and starting supplies in intro | 6 | 8 × 8 each, display 32 × 32 | PNG, transparent | Static | Crisp single-colour pixel silhouettes with text labels | I |
| UI03 | Station label, Next tag, ration checkmark and Needed help marker | House, allocation and ending | 4 styles | 16–24 px markers, labels resize | Godot controls and simple shapes | Static | Bold edge and real text | E |
| UI04 | Source Sans 3 Regular/Semibold for body and controls; EB Garamond variable font for headings, dates, and title cards | All screens | 2 families | Scalable | TTF | None | Readable sans paired with restrained serif | E |
| UI05 | Door icon | Window and executable | 1 | 64 × 64 master and multi-size ICO | PNG, ICO, optional alpha | None | Legible at 16 px | O |
| UI06 | Closed mending ledger | Worktable | 1 | 32 × 20, display ≤128 × 80 | PNG, transparent | Static | Worn brown cover, visible stitching, original silhouette | E |
| UI07 | Open ledger backing | Intro, decision, ration, result and notes pages | 1 | 211 × 152 master, logical 844 × 608 | PNG with transparent outside, or Godot style boxes | One fade/settle | Balanced warm pixel-edged leaves, central stitched gutter and clean text zones | E |
| UI08 | Food shelf states | Cupboard | 2 overlays, plus bare shelf | 30 × 18 each, display ≤120 × 72 | PNG, transparent | Swap on turn/current stock change | Bread and wrapped portions, Full and Low | I |
| DOC01 | Selected September bill figures | E07, ledger, notes | 1 reusable panel | Up to 760 px logical width, scrollable | Godot controls and text | None | Typed excerpt with record credit | E |
| DOC02 | Exterior notice text | Title over a paper backdrop | 1 | 230 × 45 logical or sized to text | Godot label and panel | None | Clear even at reduced size | O |

Ledger entries and person-condition indicators are generated layout, not baked images. Use static shapes drawn in Godot for them. Source Sans project licence. [Adobe Source Sans](https://github.com/adobe-fonts/source-sans)

### 9.3 Sound

All assets here are original, recorded or suitably licensed. No voice playback. One-shot playback is non-blocking. Each meaningful cue has a caption or an equivalent text line. Never raise volume to startle.

| ID | Sound and use | Qty | Format and duration | Priority |
|---|---|---:|---|---|
| SFX01 | Warded key turn or scrape. E01 and E08. | 1 | Mono 48 kHz 16-bit WAV, 0.8–1.2 s | E |
| SFX02 | Two soft knuckle taps. E03 and X06. | 1 | Mono 48 kHz 16-bit WAV, 0.8–1.4 s | E |
| SFX03 | Dry blanket shift. E02 and E06. | 1 | Mono 48 kHz 16-bit WAV, 0.7–1.2 s | I |
| SFX04 | Passing wooden cart. E05. | 1 | Mono 48 kHz 16-bit WAV, 2–3 s | I |
| SFX05 | Quiet paper shift for the evidence panel. E07. Caption separately as “[Margaret turns a page.]” if included. | 1 | Mono 48 kHz 16-bit WAV, 0.5–1 s | O |
| SFX06 | Door bolt slides away. Release. | 1 | Mono 48 kHz 16-bit WAV, 1–1.5 s | E |
| SFX07 | Optional distant, low single bell. Turn 7 entry only. | 1 | Mono 48 kHz 16-bit WAV, 2–4 s | O |
| AMB01 | Quiet timber-room and wind loop. | 1 | Stereo 48 kHz OGG, 25–40 s | I |
| MUS01 | Low original sparse drone on the house screen. | 1 | Stereo 48 kHz OGG, 30–45 s | O |

## 10. AI Asset-Generation Prompts

Use the shared style block plus one asset prompt. Feed the approved room or character sample as a visual reference where useful. An image generator may produce a larger draft. Rebuild or clean it on the native grid, with nearest-neighbour scaling for existing pixel drafts and a manual redraw where needed. Remove halos around transparent sprites, align frames and check the final PNG at 1× and at gameplay size. Generate backgrounds and named people individually. Use an exact aligned strip for icons or flame. Keep all functional UI text native.

### 10.1 Style block

> Original low-resolution 2D cartoon pixel art for a modest mender’s household, City of London, autumn 1665. Deliberate square-pixel clusters, one-pixel edge accents and a shared limited palette in slate, soot, muted umber, olive and old linen. Slightly enlarged heads and deliberately posed shoulders, hands and eyebrows. Serious, tired expressions. Cold overcast window light, one weak amber hearth, clear silhouettes in large deep shadows. Show ordinary period clothing and practical objects. Preserve exactly one apparent art pixel size. Use broad stepped bands. Omit painterly wash, vector curves, antialiasing, smooth gradients, blurred lighting, writing, gore, modern fixtures and references to an existing game’s character or prop designs.

### 10.2 Visual prompts

| Asset | Individual prompt |
|---|---|
| BG01 | “Original full-screen, fixed front-facing illustration of a modest mender’s house shut during the London plague, autumn 1665. 320 × 180 opaque 16:9. Using positions in the 1280 × 720 logical canvas, place a worn cupboard around (83, 221), high leaded window around (699, 92), table around (599, 442), bed around (863, 326), and shut inside face of the plank street door around (1102, 183). Hearth at far left. Leave standing space at x450, seated space at x290, and space on the mattress to add figures as separate sprites. Leave a bare patch of the left shelf for provision overlays and space at the near table edge for a closed book. Across the window show just hard grey sky and a closed opposite shutter. Faded slate and damp plaster in broad pixel clusters, a few ember pixels, light that falls off in steps. Omit people and words. Keep door, bed and silhouettes distinguishable at dusk. No top or bottom interface or collage borders.” |
| BG02 | “320 × 180, 16:9 opaque exterior close-up. Closed plank door on right, iron latch and a simple red painted cross. Blank space above cross for a small notice added later. Plaster and damp timber built from large, clean pixel shapes in a narrow pre-Fire lane. Dark readable negative space across left half for menu. Grey dusk and subdued edge light. No figures, no lettering.” |
| SPR01 | “30 × 55 final trim, transparent full-body sprite of Margaret Ward, 34. Working mender in undyed linen coif, russet wool bodice, faded indigo skirt and simple apron. Face turned slightly towards the left. Hands meet at waist, flat feet and a clear front three-quarter silhouette. Slightly oversized head and small expressive eyebrows. Upper-left dim window light. No background, floor or drawn shadow.” |
| SPR02 | “44 × 28 transparent horizontal cutout of Thomas Ward, 36, plain linen shirt, short dark hair and stubble. Reclines gently with head at right and brown wool blanket over legs to the left, tired alert eyes picked out in two or three pixel clusters. Proportions fit a low bed viewed front-side-on. Pillow and folds included. Exclude mattress, bed frame and ground shadow.” |
| SPR03 | “26 × 38 transparent sprite of Nell Ward, 11. Seated on plain oak stool, faded olive wool, plain linen cap and patched apron, folded scrap at lap, feet visible. A compact cartoon child silhouette and attentive eyes, near frontal view. Include stool, omit wall and contact shadow.” |
| SPR04 | “Match the approved Thomas sprite exactly at 44 × 28, identical head position and blanket, same view and crop. Raise his shoulders slightly with the same pillow. No new bed or extra items. Transparent edges.” |
| POR01 | “Head and shoulders of Margaret as approved, square 32 × 32, opaque smoked-plaster background, 12% safe margin. Quiet direct gaze angled left, linen coif and russet bodice. Upper-left cool light, no labels or frames.” |
| POR02 | “Head and shoulders of approved Thomas in a quiet linen shirt, pillow at edge, slight stubble, dark cropped hair. Match Margaret’s pixel scale, background and 12% margin. 32 × 32 opaque. Understated tiredness without disease marks.” |
| POR03 | “Head and shoulders of Nell, 11, linen cap and faded olive wool, eyes looking up at a speaker, small folded scrap at lower edge. Square 32 × 32 opaque smoky plaster ground, 12% margin, approved portrait crop and pixel scale.” |
| POR04 | “Head and shoulders of Elias Pike, 45, short beard, undecorated felt hat and a worn slate-brown wool coat. Mild fatigue, watching the doorway, no insignia. Same square 32 × 32 portrait, opaque smoked background, 12% margin and stepped window light.” |
| POR05 | “Head and shoulders of Joan Bell, 38, a working laundress with a faded ochre shawl and plain linen cap. Direct hesitant expression, cool daylight, dark neutral plaster background. 32 × 32 opaque, 12% margin, matching crop and scale.” |
| UI02 | “Six centred monochrome warm cream silhouettes, in this exact order left to right: bread portion, coin, oil lamp, stoppered vinegar bottle, folded wool blanket, sewing box with needle and thread. One aligned transparent 48 × 8 strip, six 8 × 8 cells, no gaps or overlays. Forms legible at 32 display pixels, no lettering.” |
| UI05 | “64 × 64 pixel-art app icon, plain plank door with muted red cross, ivory outline and dark filling, clean silhouette, alpha outside shape, no labels, clear at 16 pixels.” |
| UI06 | “One isolated closed brown household account book from 1665, 32 × 20 transparent, seen from shallow above to sit on the front half of a real worktable, heavy cloth-bound boards, worn brown leather spine, two plain bands of stitching, small corner of warm blank paper showing. Straight, compact rectangle, no labels, tags, stamps, brass ornament or ties. Match the room’s cool overhead light and clean pixel edges.” |
| UI07 | “Flat frontal view of a compact seventeenth-century mending account ledger opened as a balanced two-leaf spread, 211 × 152 transparent outside, matte beige rag paper, nearly straight edges with restrained wear. Center the stitched gutter. Give both leaves equal usable width and clean pale space for native text. Original period ledger, no lettering, figures, parchment rolls, ribbons, tabs, arrows, wax seals or pointers.” |
| UI08 | “Two matching cutouts for a dim, left-facing wooden shelf in 1665. Each 30 × 18 transparent with identical contact edge. Full has a few coarse wrapped bread portions beside a plain sack. Low has a single small wrap with the sack folded back. Keep them muted, modest and readable at 120 × 72. No shelf, shadows beyond the foot of the sack, jars, lettering or labels.” |
| AN01 | “One 64 × 16 transparent row of four 16 × 16 cells. A small amber pixel flame fixed to the same base at x8 y13 within every cell. Frame 1 short upright, 2 taller leaning one pixel left, 3 tallest upright, 4 short leaning one pixel right. Play left to right at 6 fps. No travel, shadows, sparks or labels.” |

### 10.3 Audio prompts and production

Use “Original, natural isolated Foley for a quiet 1665 timber house. Gentle level, no speech, no recognizable melody, no modern machinery.” Verify licence for each sourced recording. Foley on real timber, metal, paper and cloth is a quick option.

| Asset | Prompt or recording brief |
|---|---|
| SFX01 | “Worn iron key turns once in a dry latch, close timber muffles the scrape, soft stop, about one second.” |
| SFX02 | “Two quiet knocks from the other side of a plank, about 250 milliseconds apart, hollow and clear, no slam.” |
| SFX03 | “A rough linen and wool blanket slides a short distance over rough boards, one soft movement, one second.” |
| SFX04 | “Distant wooden cart with two small wheel bumps and axle creak on a muted rough lane, pass and fade within three seconds.” |
| SFX05 | “Turn a single rough paper page in a small book, no unfolding flourish, under one second.” |
| SFX06 | “A long iron bolt draws back and stops against warm dry wood, restrained, 1.2 seconds, no slam.” |
| SFX07 | “A quiet, distant single bell in a largely empty lane. 2–4 seconds, soft edges, no rhythmic repeat, voice or swell.” |
| AMB01 | “Quiet sealed timber room, faint autumn wind and occasional wood settling. Seamless 30-second stereo loop, no voices or notes.” |
| MUS01 | “Sparse original bowed note and soft low drone, at most three tones across a 40-second seamless loop, no percussion, swelling or quotation.” |

### 10.4 Delivery, review and fallback

- C and D lock the full-screen room and ledger placement from §12 first. C approves the closed ledger and one portrait before producing more figures. B reviews clothing, furniture, marked exterior placement and visible equipment. D verifies the crop and opacity in the real UI.
- Export PNGs at native sizes with snake_case filenames prefixed by asset ID. Test a shared palette sample showing the room, Thomas and the closed ledger before producing the remaining art. Record tool or maker, date, prompt or URL, licence, human reviewer, runtime filename and source credit. Import final files only.
- For the ledger backing, use two native paper-coloured stepped panels and a stitched gutter. For room and title fallback, block in simple pixel silhouettes at 320 × 180, including a separate exterior cross on the title door. For people, use simple small sprites on the same grid. For portraits and icons, use labelled text. For required cue audio, record key, knock and bolt Foley. Keep the historical figures as typed content.

## 11. Godot 4.x Technical Design Specification

### 11.1 Configuration

| Item | Decision |
|---|---|
| Engine | Godot 4.7.2 Standard, matching export templates, GDScript during implementation. |
| Target | Offline Windows x86-64. Export release EXE and PCK into the same folder inside a ZIP. One Windows device is assumed available for testing. |
| Rendering | Compatibility, flat 2D. Use nearest-neighbour filtering for room, sprites, pixel icons and ledger textures. Disable mipmaps for these art textures and use lossless imports. Use native full-resolution text and controls. No dynamic lighting requirement, physics or continuous turn calculation. |
| Logical canvas | 1280 × 720, 16:9. Full-screen illustrated room. Room-edge controls and the left-offset ledger are placed using the bounds in §§6 and 12. |
| Resizing | Fit the game inside the largest centred 16:9 rectangle whose dimensions are integer multiples of 320 × 180. At 960 × 540 use ×3 art and at 1280 × 720 use ×4 art. At in-between window sizes, letterbox to the largest fitting art scale. Map the 1280 × 720 logical controls into the same rectangle. Render fonts natively and snap artwork origins to the art grid. |
| Input | Native GUI mouse and focus actions, custom ledger and pause/back actions. Reject held activation across steps. |
| Audio | Master, Effects and Ambience buses. One event sound at a time. Reuse SFX02 for the Day 26 return. Reserve the opening bolt for END01–03. If supplied, play SFX07 once on Turn 7 entry with the §8 caption. Persistent ambience only if asset exists and only while in the house. Captions independent. |
| Persistence | Settings only. Full session state remains in memory. No online service, runtime AI, game saves or account. |

Official references. [4.7.2 Standard](https://godotengine.org/download/archive/4.7.2-stable/) · [Multiple resolutions](https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html) · [Focus](https://docs.godotengine.org/en/stable/tutorials/ui/gui_navigation.html) · [Windows export](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_windows.html)

### 11.2 Scenes and system ownership

| ID / scene | Conceptual node structure | Responsibility |
|---|---|---|
| SC01 AppRoot | Control → ScreenHost, OverlayHost, settings/audio service | Swap screens, hold session and user settings, own global back routing and apply approved sound cues. |
| SC02 MainMenu and Intro | Control → Background, card containers and buttons | Title and intro as two screen states under one scene. Read fixed stock at intro. Create a new run only on accepted Begin. |
| SC03 House | Control → full-screen Room, edge controls, notes host | Date, room button focus, inspections and current ledger launcher. Always redraws from RunState snapshots. Room remains visible when ledger is open. |
| SC04 Room | Control → background, set and figure layers, tint and native buttons | Draw the full room, hover/focus labels, person hotspots and closed ledger. Hide Thomas’s cutout when away or deceased. Optional food art reads current Food. Tint clips to art. |
| SC05 LedgerShell | Control → scrim, two-leaf backing, account margin, scroll body and footer | Encounter, trip, reactions, ration, close, history and ending use one visual shell. Native text and controls sit above UI07. The presented page follows RunState or read-only navigation. X05 keeps its readable odds list. |
| SC06 RationPage | Control → ration rows, preview summaries and actions within LedgerShell | Reads pending selection from the controller, shows projected condition and stock, and opens the close page once the commit succeeds. |
| SC07 PastEntriesAndDetails | Control → title, scroll region and Back or Close | Render Past entries in LedgerShell. Render supply and person detail in a short inspection sheet. Preserve caller, focus and scroll. Reads snapshots only. |
| SC08 PauseAndSettings | Control → modal panels, native sliders and toggles | Pause, confirmation, accessibility settings. Restore previous phase and focus on return. |
| SC09 EndingAndHistory | Control → room with ending tint, LedgerShell, notes pages | Uses the final open or closed doorway treatment, one of five scripts, notes and source list. Back or replay routes through AppRoot. |

**RunState.** Single authority for invariants and rules. Expose snapshots, action eligibility, previews and transition results. Keep pure calculations independent from Control, playback and rendering. Initial stock is set once. A view can request inspection, event or trip commit, ration preview/toggle, ration commit and phase continuation. A view cannot mutate resources or draw randomness. RunState consumes one run-local roll after validating X05.B and before presenting its result. Allow passing a forced roll in development tests. Expose only observations due on the current turn to UI snapshots. Ledger open/close, inspection, focus and Past entries belong to presentation state, with no resource writes, scene event effects or random draws.

**Content.** One small ordered human-readable content file for turn and event data, one for reflection and citations. Store dialogue and display outcomes as supplied in §7. Derive resource previews and ration results from RunState. Use JSON or typed Resources, with JSON as the team handoff default. Systems use identifiers IT01–IT06, ST01–ST05, E01–E08, F05/F06, X05–X08 and END01–END05. Distinguish date display from computation. Use scripted day ranges. Asset filenames include ID and use snake_case.

| Record | Required fields |
|---|---|
| Turn | ID, start/end day and date, title, opening line, tint, active E ID, any entry follow-up |
| Encounter | ID, station, portrait if any, priority cue, ordered speakers/lines, evidence if any, conditional lines, enabled actions and reactions |
| Event action | ID, label, availability flags, required stock, stock costs, signed personal Weariness changes, tags, preview text for future effect, reaction |
| Follow-up | ID, trigger flag, turn, speaker/text, signed change, record label |
| Trip | Optional decision, locked result visible internally only, dated resolved beats, currently observed consequence, Thomas’s presence and clearance |
| Ration result | Turn, three named statuses (served, unserved, away or deceased), before/after Weariness when relevant, Food spent/left and first-help flags |
| Ledger entry | Unique source ID, date, event/turn label, committed response and actual deltas, reaction or short evidence excerpt. Ration rows include all three people. |
| Ending snapshot | Totals, final status for all three people, Weariness for living people, Needed help histories, ration counts, observed trip journal, clearance and ending ID. |

### 11.3 Phase transitions and presentation

The book can close to the current room at any gameplay stage using **Look around**. It can reopen to the exact current page without choosing, spending, advancing or reordering the run. One visual shell hosts the current step, with separate read-only routes for history and inspection. State is unchanged by navigating back from those routes.

| Phase | Permitted progression |
|---|---|
| Turn entry | Apply any X06/X07/X08 effect first, then F05/F06. Set Encounter ready and show the updated room. Store the dated lines for Today’s entry. |
| Encounter ready | The book object, primary room button or matching station opens Today’s entry. Show the date, opening line, applicable follow-ups and core encounter together. Opening a view does not commit an action. |
| Encounter active | E04 and the held-clearance E08 log and open Rations on Continue. Other encounters commit one eligible choice and open its result page. |
| Encounter result | Continue opens the Trip decision after E05. Otherwise show the Rations page. |
| Trip choice and result | Commit a validated Stay or Send. Send commits one hidden draw with the travel effect. Show immediate result, then Rations on Continue. |
| Rations | Toggle or quick-select previews. Confirm commits once, records exhaustion, moves to the Turn close page and shows the final date of the interval. |
| Turn close | **Next turn** closes the ledger to the next room then opens the next dated phase internally. **See the morning after** creates the frozen ending snapshot. |
| Ending | Use the room’s appropriate door state behind the final ledger. Historical notes opens the debrief and sources. Replay opens Intro. |

Use a modal input layer while the ledger or an inspection is open. Forward no pointer input to the underlying room. Suppress key repeats, reject stale action IDs and disable activation while committing. Changing a page requires a fresh press. Focus and scroll restore when closing Past entries or returning from settings/pause. **Look around** preserves ration selections and the exact page or result. Reopening resumes that content. Use stable event keys to prevent repeated resource effects, knocks or bell. Reopening the ledger does not reveal a future trip result.

Validate fixed supplies, content IDs, eight encounter order, five-day cadence, trip roll intervals, event eligibility and mandatory-fallback routes. If optional imagery is unavailable, the ledger paper and any markers use native rectangles, strokes and text. If optional audio is unavailable, keep its text cues only where they describe useful information. The experience works offline.

## 12. UI, Controls, and Player Interactions

### 12.1 Room and open ledger layout

The living room and physical ledger are the two main modes. The player should be able to name something in the house that changed before opening the next entry. A new turn lands in the room with the current date and one obvious button. Opening the ledger brings paper forward. Keep both modes in the same camera frame.

| Area | 1280 × 720 logical layout and interaction |
|---|---|
| Room | Full art at (0, 0), with the five assigned hotspots in §6. Put the date chip at (24, 20), **Past entries** at (1008, 20), **Pause** at (1160, 20), and **Open today’s ledger** at (24, 642). Reserve 44 px height for buttons. When re-opening mid-turn, label the CTA **Return to ledger**. An active room station displays a small written **Next** label. |
| World view details | Cupboard opens a short supply sheet with six entries and exact counts. Select a visible person or their name label to open a similar sheet with Weariness, symptoms and last ration. The bed keeps Thomas’s label visible when he is Away or Deceased. Portraits are optional. Present members at 8 show a small “Needs help” label with readable backing. |
| Captions over room | Anchor to lower right above y640, independent of the art. Two lines maximum for short sound cues. When a ledger page is open, repeat relevant information on the page without adding a second overlapping caption. |
| Open ledger | Outer backing at (48, 80), width 844, height 608. The rightmost 388 px of the room remains beyond it. Use dimming behind the paper, keeping the door and bed identifiable. Draw the paper as a static backing, with native controls for text and actions. |
| Left account leaf | x72–452, y112–650. Shows date range, Food count, three named statuses and **Past entries** and **Look around** when available. Use the space below the account for contextual guidance and ration shortcuts. Keep numeric values and status words readable. |
| Right narrative leaf | x490–864, y112–602. Page heading, dialogue, results, ration list or evidence. Add margin rules sparingly and keep paragraph areas plain. Content scrolls inside the leaf at both text sizes. |
| Footer | x490–864, y610–666. Pin the primary written page action if it fits. Where multiple long actions are needed, put them in the reading column and scroll focused controls into view. Use **Read choices** to bring the first available choice into view on long encounter pages. Use labels such as **Continue**, **Serve selected portions** and **Next turn** with a simple underline or outline. |

At 960 × 540 preserve the same composition with ×3 pixel art and scaled native text. At 1280 × 720 use ×4 pixel art. Large Text keeps the frame and scrolls leaf content. If the account leaf is crowded, allow its contents to scroll or wrap without overlapping the controls. Use minimal badges. Every visible change has a legible label and focus ring. Darken the room selectively. Paper, hit states and dates stay readable.

### 12.2 Screen and page contract

| Page or view | Display and behaviour |
|---|---|
| Main menu | Use the original marked exterior door artwork and title. **Start Game**, **Settings**, **Sources and Credits**, **Quit**. Focus Start. |
| Intro | Use the room and a short first ledger page with §7 text, six starting quantities, **Begin the watch** and **Back**. |
| Room at turn opening | Show art, date, subtle room changes and the closed ledger. The primary button, the book or active station opens the dated page. |
| Today’s entry | Show the turn title, date interval and opening line. Present any observed follow-up dialogue and actual changes, followed by the current event. Include captions, attributed lines, evidence and labelled choices. Explain any disabled option. On a successful action show its reaction and actual effects on the same paper. |
| Trip decision | Use the same leaves. Give costs, expected return date and the four risk lines their own ruled block. **Keep Thomas inside** and **Send Thomas to look for food** appear as full written options. The first actionable choice is Stay. Show only the immediate result after committing. |
| Ration page | Use three ruled rows in family order with names, current and projected Weariness, a **Serve 1 portion** selection and any reason the row is unavailable. Show remaining Food and selected Food. Provide **Serve everyone here**, **Clear selection** and the confirmation from §5. Keep the account summary visible. |
| Turn close | On the ledger page, show the closed-through date, actual Food spend and each person’s result. Show any current need for help. **Next turn** returns to the room; at Turn 8 use **See the morning after**. **Past entries** opens the read-only history. |
| Past entries | Read-only dated ledger entries extend the same book’s visual language. Newest first. Show actual effects, household record and documentary excerpts. Back returns to the caller and restores focus/scroll. Empty-state copy is in §7. |
| Pause and settings | A simple inset dark panel over the room or book. **Resume**, **Settings**, **Restart run**, **Main menu**. Restart and main menu require “Leave this run? Its progress will be lost.” Settings expose Effects 70%, Ambience 45%, **Large text**, **Reduce motion**, **Fullscreen**, **Reset to defaults** and **Back**. Toggles start off, volumes work independently and settings persist. |
| Ending and historical notes | Keep the final room and corresponding door light behind the ledger. Show ending text, household and stock results, then **Historical notes**, **Play again** or **Main menu**. Notes use two dated pages with **Next** and **Back**, followed by **Sources and Credits**. Credit URLs remain readable and copyable offline. |

### 12.3 Interaction and accessibility

| Control | Function |
|---|---|
| Mouse | Activate room spots, named people, buttons and ration rows. Hover shows outline and written label. Each actionable hit area is at least 44 × 44 logical px. |
| Tab / Shift+Tab | On room entry, start at the primary ledger button. Continue through Past entries, Pause, Door, Cupboard, Bed, Window, Worktable, Margaret, Thomas and Nell, then loop. Inside the ledger trap focus within the active page. |
| Enter / Space | Activate the focused control. One fresh activation per commit. |
| Arrow keys, wheel, Page Up / Down | Native navigation, sliders and scrolling. Only the active reading panel scrolls. |
| L | Open or return from Past entries on gameplay screens and ledger pages. Ignore in unrelated dialogs. |
| Esc | Close a read-only item or history view to its caller. During gameplay, Esc opens Pause. In Pause it resumes. Use the dedicated **Look around** action to close the active decision view without changing it. In intro, notes and credits, Esc acts as Back. |

At entry, focus the page heading or scrollable reading region. Make group focus discoverable by text and outline. Keep large-text choices, disabled reasons and the trip odds readable without hovering. Captions and native text support muted and keyboard-only play. In the open/close transition use a subtle lifting motion and simple fade from §8. Audible page motion is optional. Match the paper through the whole flow and keep the figures and door in the same position behind it.

## 13. Four-Person Team Responsibilities

Budget about **23–25 hours per person** across the seven working days. Replace A–D with names on Day 1. A owns rules and integration. B leads historical and academic deliverables. C leads art. D leads interaction and release. Everyone plays a full run and reviews one other person’s outputs.

| Member | Owns | Specific production outputs and dependencies |
|---|---|---|
| A · Mechanics and integration | RunState, eight-turn progression, all effects, single trip draw, ration eligibility and endings | Own SC01 routes and SC03 controller. Agree content contract with B and modal/preview calls with D. Integrate scripted paths into a playable run on Day 3 and verify branches for release. |
| B · History, writing and evaluation | H01–H16, exact dialogue, event values in data, debrief and course report | Enter all eight turns, two social follow-ups and the trip beats, review terminology and actual 1665/1666 distinction, provide credits evidence and lead playtest questions. Needs A’s record format, C’s reference images and D’s build. |
| C · Art and composition | Fixed room, title, figures, tint modes, stock visuals, art provenance | Deliver SC04 room art and anchors, the closed ledger and the paper treatment first, then matching portraits/icons if feasible. Review period plausibility with B and screen crop with D. |
| D · Interface, audio and release | Menu and supporting cards, keyboard focus, ration UI, audio, export and package | Own SC02 and SC05–SC09 interfaces, LedgerShell, scene-anchor interaction, styles, navigation and settings. Use A’s previews and state. Use B’s exact text and C’s visuals. Record/supply key, knock and bolt. Coordinate one group submission. |

**Day 1 agreements.** Confirm instructor scope request, approved engine and templates, full-screen room and ledger grid, supply and weariness rules, scenario dates and spoken text, scene ownership, naming and attribution. Record substantive decisions and each person’s work in one place. A and D review integration daily. B and C check source-to-art and source-to-dialogue at asset review. Keep one primary editor per scene and review only the interface seams jointly.

## 14. Seven-Day Development Roadmap

Development days below are distinct from the eight story turns.

| Day | Target | A | B | C | D | Deliverable and acceptance |
|---:|---|---|---|---|---|---|
| 1 | Set boundaries and prove toolchain | Project/engine, version control, fixed state and phase contract. Coordinate scope request. | Recheck clause and bill, initialise structured text and report skeleton. | Greybox the full room, door and bed reveal area, ledger silhouette and gloomy pixel palette. | Trial same-version Windows release export, build 1280 × 720 shell and keyboard focus. | Agreement on state, geometry and content fields. Windows smoke export and focus check. |
| 2 | Play the first turn | Resolve E01, ration toggles and commit, store distinct person results. | Enter all initial story records, check every resource command and date. | Deliver room draft and Margaret reference, start two other silhouettes. | Build the book-open flow, reusable ledger backing and encounter/ration pages. Record key/knock/bolt. | From title to Turn 1 close with correct preset counts, all three condition results and no repeat spend. |
| 3 | Full greybox | Load eight events, the single trip, its dated outcomes, exhaustion records and endings. | Verify chronology, all source labels, outcome lines and report structure. | Place room art and three figures, title crop. | Wire pause, notes, ledger and settings into export. | Complete title-to-ending Windows greybox. Verify all five ending IDs and one muted keyboard run. |
| 4 | Replace placeholders and audit | Fix edge cases, verify single food addition and trip replay safety, freeze gameplay values. | Check public text against sources and all script variants. Verify object-count assumptions in debrief. | Final full-screen pixel room, cold turn tints, empty-bed read and original pixel-art title. Review art with B. | Accessibility, real evidence text, core Foley, all modal and focus paths. | Feature-complete build and provenance log. Check two window sizes, exhausted recipient and full ledgers. |
| 5 | Audience test | Diagnose and fix gating, confusing preview or progression problems. | Obtain two or three playtests, collect anonymous answers and edit report. | Fix misread stations or art inconsistencies. Add portraits or icons only if core is stable. | Observe keyboard and muted runs, fix scroll and focus problems. | Document one observed issue, its change and any repeat check. Run all scripted traces after adjustments. |
| 6 | Candidate and rehearsal | Verify every trip result and ending threshold again, tag candidate. | Finish report, sources, media credits and four contribution statements. | Audit filenames, original assets and credits. | Clean ZIP, offline smoke test on another Windows device if available, run rehearsal. | Release candidate, report and run guide. |
| 7 | Final checks and submission | Retest blocker fixes with the exact package. | Verify report against assessment table and agreed scope. | Check exact release asset list and credits. | Check BB requirements and deadline, coordinate single group submission. | Complete playable game, report, bibliography/credits and contribution statement. |

**Presentation rehearsal.** Show the quiet house, open the ledger from the table, make a ration choice, then show how the room or roster reflects a later turn. Two minutes are sufficient. The course brief governs whether any live presentation takes place.

## 15. Minimum Viable Game and Scope Priorities

| Priority | Features |
|---|---|
| Must-have | Fixed household and exact six-entry stock. Eight turns, eight core events, one offscreen trip decision with four outcomes, named individual allocation and Weariness, reusable blanket and kit, five endings and two debrief pages. One original gloomy house rendered in cartoon pixel art, five stations, a visible closed book and one reusable working ledger with readable paper. Direct mouse and keyboard actions. Original dialogue, source/fiction labels, full keyboard and mouse flow, captions, pause, ledger and readable text. Key, knock and bolt Foley. Offline Windows package and course deliverables. |
| Should-have | Matching portraits, stock icons, two food-shelf overlays, cloth/cart effects and quiet room tone. |
| Nice-to-have | Quick pose change, title notice, export icon, optional bell and paper sound, and subtle hearth animation. |

**Recovery priorities.** Drop music, flame and optional poses first. Then drop portraits and icons in favour of named text, use native paper-coloured panels for the ledger, and replace weak generated art with consistent shapes. Keep the full-room to open-book rhythm, crisp pixels and muted palette. Preserve the ration choices, historical evidence and one bounded supply opportunity. If the complete game becomes infeasible, consult the instructor about an agreed prototype and disclose the delivered scope in the report. Baseline scope uses the one optional trip card with no travel scene, combat, movement, store, further resupply, random event bag or infection simulation.

## 16. Testing and Acceptance Criteria

| ID | Acceptance check |
|---|---|
| QA01 · Fixed start | Start a new and repeat run. Both start on 19 September with IT01–IT06 = 18, 2, 1, 1, 1, 1 and Weariness = 1, 3, 1. No stock selection precedes play. Item and person order is stable. |
| QA02 · Stock invariant | Start and inspect all six items. Rations and gifts spend the displayed amount. Only X06 can add Food, once and by exactly three. Caught and Stay add zero. All five other entries are nonincreasing. |
| QA03 · Schedule | Eight core encounters and eight ration steps. X05 after E05 only; X06 on 14 October, X07 on 19 October and X08 on 24 October when applicable. Final screen on 29 October with clearance or continued confinement. |
| QA04 · Costs and blocked routes | Check oil/vinegar single use and exact coin/food costs. At Thomas Weariness 5 allow trip; at 6 disable it. On baseline clearance the booked order requires E01.B, kit and Margaret below 8. |
| QA05 · Simultaneous ration | Test Food 0, 1 and 3, no costs on toggle and simultaneous deltas on confirm. Exclude Thomas while away, then while deceased on the fatal route. An absent/deceased row never takes food or receives a ration Weariness change. |
| QA06 · Help record | End at 8 and log first help. Repeat 8 with no second first-help entry, then bring condition below 8. A temporary 8 before a ration which ends below 8 creates no entry. Recovered characters remain eligible for a better ending. |
| QA07 · Branch trace | Reproduce all rows in §16.1. Check Day 40 current exhaustion, Coin and booking rules, and the priority of held clearance and death. |
| QA08 · Follow-ups | Test F05/F06 once and in their stated order relative to trip beats. Confirm the catch effect, sickness effect and death state apply only once. |
| QA09 · Repeated input and hidden state | Double-click Send and hold Enter. Verify one roll, one set of costs, no reveal of future outcomes in ledger/UI and no reroll after pause or redraw. Stay takes no roll. Restart resets trip and dated effects. |
| QA10 · Control and UI | Entire run with keyboard, another muted with mouse. Confirm disabled reason text, focus restore, obvious cost and shortfall. Read all evidence at normal and large text, at 960 × 540 and 1280 × 720. |
| QA11 · Historical integrity | All published dates and counts, distinction between initial and renewed fever, reporting and possible return by parish officers, and no automatic clearance after the renewed case. The debrief labels the trip odds and diagnosis outcome as reconstruction. |
| QA12 · Build | Clean Windows export boots offline with both EXE and PCK. Target title ≤5 seconds on a Windows integrated-graphics laptop and at least 30 fps while interacting. Readable UI and responsive cards in a full run. Settings persist and reset after app restart. |
| QA13 · Sources and report | Credit named authors, material used, all four contributions and the design reference. Report covers the brief’s eight areas. Ensure the submitted package matches the scope agreed in advance. |
| QA14 · Trip boundaries | Force rolls 1, 55, 56, 80, 81, 95, 96 and 100. Confirm filled bands, identical Day 26 appearances for the two future illness paths and no release sound in either held route. |
| QA15 · Room-to-ledger | At 1280 × 720 and 960 × 540, open the book from the table, fallback button and an active station. Keep the door and bed visible, with no input leaking through the book. Next turn lands in the room. Look around and Past entries return to the exact pending page, including ration picks and uncommitted trip choice. |
| QA16 · Gloom and visibility | Check T1, T7 and both door states after T8. Cold light, quiet lane and a narrow door seam are readable. Paper text and controls remain legible under every tint. At 960 × 540 and 1280 × 720, check crisp sprite outlines, aligned art layers and no fractional texture scaling. Thomas’s absence clears only his sprite and displays the correct status. Muted mode and reduced motion retain all information. |

### 16.1 Reproducible examples

Notation lists **event choice / ration recipients** for each turn. M = Margaret, T = Thomas, N = Nell. “Read” is E04 Continue. The order of recipient letters has no effect. Weariness is shown as Margaret / Thomas / Nell. All four rows below choose Stay at X05. Costs and follow-ups use §§5 and 7.

| Trace | T1 | T2 | T3 | T4 | T5 | T6 | T7 | T8 | Result |
|---|---|---|---|---|---|---|---|---|---|
| QA07a · Parish and reserve | A / MTN | A / MTN | A / MTN | Read / T | C / M | A / N | A / TN | B / MTN | Food 0, Coin 2, oil 0, vinegar 0; W 0/0/0 and no Needed help. Both follow-ups occur. **END01**. |
| QA07b · Coin gone, work unbooked | B / MTN | C / MTN | B / TN | Read / MT | C / M | A / MN | C / TN | B / MTN | Food 0, Coin 1, oil 1, vinegar 1; W 0/0/0 and no Needed help. Only F06 occurs. **END02**. |
| QA07c · Same run with the order | B / MTN | C / MTN | B / TN | Read / MT | C / M | A / MN | C / TN | A / MTN | Food 0, Coin 1, oil 1, vinegar 1; W 3/0/0 and no Needed help. Work booked. **END01**. |
| QA07d · Margaret recovers | A / TN | C / TN | C / TN | Read / TN | D / MN | A / MN | C / MTN | B / MTN | Food 0, Coin 2, oil 1, vinegar 1. W 1/0/0. First need logged Turn 4 and later recovered. **END01**. |

**Additional traces.** These are checks of the specification before runtime playtesting.

- **QA07e.** Same event choices as QA07d, serve TN in every turn and choose Stay. End Food 2, Coin 2, oil 1, vinegar 1 and W 8/0/0. First need on Turn 4, still Exhausted on Day 40. **END03**.
- **Trip trace setup.** Run T1 A/MTN, T2 A/MTN, T3 A/MTN, T4 Read/T, T5 D/Send/MN, T6 A/TN and T7 C/MT. Thomas goes out at Weariness 0 and gains 2 on departure. At T5 close he has no ration update.

| Trace | Test roll | Turn 8 | Verify |
|---|---:|---|---|
| QA07f · Safe return | 1 | B / MN | Day 26 +3 Food, final Food 2 and W 0/2/1. **END01**. |
| QA07g · Caught | 56 | B / no portions | Day 26 +0 Food, Thomas +2 additional Weariness. Final Food 1 and W 2/2/4. **END02**. |
| QA07h · New fever, alive | 81 | Read / MN | Day 26 +3 Food. Day 31 +2 Thomas Weariness and clearance held. Final Food 2 and W 0/3/1. **END04**. |
| QA07i · Fatal branch | 96 | Read / MN | Same visible result through Day 31 as QA07h. Thomas deceased Day 36. Final Food 2, W 0/—/1. **END05**. |

### 16.2 Audience and release check

Ask two or three non-history students to reach the debrief without intervention. Note where they stall, whether they realise unserved people gain Weariness, whether a disabled item choice reads correctly, and whether the odds and return delay are understandable, and why any new fever delays clearance. Ask them:

1. What was Pike responsible for, and why did Thomas’s improvement leave the door closed?
2. Why did you choose one person over another or save an item? Which alternative was limited by income, work or neighbourly help?
3. What do the bill’s two categories tell us, and what remains uncertain?

Ask whether they found the book and noticed the empty room, or Thomas’s absence when applicable. Aim for independent completion and two accurate answers out of three per participant. Record actual results, a change and any limits. Verify all five endings, a keyboard run and a muted run on the exact delivery package. Confirm the playable ZIP, run guide, report, bibliography, actual media credits and four contribution entries.

## 17. Development Agent Handoff Specification

**Implement this version of Forty Days.** It is a compact, original Godot 2D game built around the pressure of rationing in a locked room. The same three people start every run with eighteen food portions, two coin units, one lamp-oil use, one vinegar use, a wool blanket and a mending kit. Begin directly under the watch. The player reads an encounter, uses an item or talks to someone, then feeds chosen members. On Turn 5 they can risk the only trip for food. One committed draw sets a dated chain of consequences. All branches remain in the same playable room. The exact rules, conditions and fixed dates are in §§5–7.

| Implementation lock | Authority |
|---|---|
| Fixed contents and calendar | §5 initial state, §6 exact eight turns, §7 authorised script. |
| Existing items and costs | §5 stock limits, trip odds and dated effects, and §7 exact conditions and copy. Food is allocated individually to living people present. |
| Historical accuracy and fiction | §3 research and §4 mapping. Thomas’s initial symptom timing is fixed. New suspected illness or death holds clearance. Label probabilities, transactions and case outcomes as reconstruction. |
| Interface and assets | §§8–12. Use the full-screen cartoon pixel-art room, pixel-aligned object anchors, small edge controls and the left-offset LedgerShell. Keep the door and bed visible beside it. Complete all actions with mouse or keyboard. Use the approved fallbacks before spending time on optional art. |
| Team, schedule and acceptance | §§13–16. Image prompts are provided for production, with inventory and fixed crop references. Check the stay and departure traces, exclusive food addition, and all five endings. |

**Implementation order**

1. Pin engine/templates, lay out the full-screen room, hotspots, closed book, ledger leaves and menu with placeholder art.
2. Implement the rule resolver, content schema and a complete Turn 1. Test rations at stock values 0, 1 and 3. Verify the transaction executes once.
3. Connect the remaining turns, trip choice, one draw, dated consequences, conditional clearance and all five endings.
4. Add LedgerShell, dated pages, read-only detail, Past entries, pause, settings and historical pages. Prove keyboard, mouse and mute routes.
5. Replace placeholders with approved asset files. Check title and room-to-ledger silhouette, gloom, legibility, focus, captions, minimum size and credits. Add optional art only after a reliable export.
6. Run acceptance traces, historical checks and audience test. Package the particular candidate that passed. Update the report with actual observations.

**Settled choices.** The room-first presentation, on-table ledger, left-offset open spread and gloomy cartoon pixel-art direction are part of the target. Starting stock, Weariness, the single supply trip, authored dates, branch outcomes and all five ending rules use the existing game balance. Minor choices include internal script names, modal container layout, exact tint strength inside the approved gloomy palette, appropriate Foley and small sprite placement adjustments. Scope agreement with the instructor and access to a Windows test device are production dependencies.
