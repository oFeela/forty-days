<p align="center">
  <img src="docs/ui-dialogue-opening/images/cuhksz_logo.png" alt="The Chinese University of Hong Kong, Shenzhen" height="64">
  &nbsp;&nbsp;&nbsp;
  <img src="docs/ui-dialogue-opening/images/gec2110_badge.svg" alt="GEC2110" height="64">
</p>

<h1 align="center">Forty Days</h1>

<p align="center">A household survival game set in plague-stricken London · GEC2110 · Godot 4.7.2</p>

---

## Summary

London, September 1665. You are Margaret Ward, a mender near Cheapside. When your husband Thomas develops a fever, Pike the watchman locks the front door. You, Thomas and your daughter Nell have nine portions of food between you. Your mending ledger becomes a record of how the three of you get by.

| In the ledger | What you decide |
|---|---|
| **Answer the door** | Pike can carry a message. Do you ask the parish to check on the family, or ask the baker to keep work for you? |
| **Share what you have** | When a neighbour asks for help, you can spare food, offer a coin or keep both at home. At the end of each watch, you choose who eats. |
| **Watch the household** | Check on fever and weariness in the room. Earlier promises and the supplies left in the cupboard shape later choices. |

## 1 · Inside the Ward house

The story spans up to eight five-day watches and has six possible endings. Open the ledger on the table to make a decision, see what changed and serve rations. You can put it down to visit the bedside or check the cupboard. At the end, the ledger records who remains and whether the parish has cleared the house.

<img src="docs/gameplay/ward-house.png" alt="The Ward family's room near Cheapside" width="49%"> <img src="docs/gameplay/mending-ledger.png" alt="The household's supplies beside the first ledger entry about Pike at the door" width="49%">

## 2 · London, after dark

On watches two through seven, you can stay inside or send one household member out for two nights. The paper map shows likely supplies and dangers in five districts. In the lanes, gather bundles and get back to the gate before dawn. A lantern can give you away, and a stained bundle can bring fever home.

<img src="docs/scavenging/1280x720/city-map.png" alt="Five districts and their routes from the Ward house" width="49%"> <img src="docs/scavenging/1280x720/return-before-dawn.png" alt="Margaret in Baker’s Alley with one bundle and twelve seconds to reach the gate" width="49%">

## 3 · History behind the ledger

The Wards are fictional. Their encounters draw on London’s plague orders, parish relief and bills of mortality. **Sources and Credits** lists 16 historical sources. The closing notes look back at the family’s experience alongside the historical evidence.

## 4 · UI polish, accessibility and bug fixes

Recent refinement focused on layout symmetry, dialogue consistency and accessibility under **Large text** and **Simple English**:

- **Old English & Simple English language switch:** The default **Old English** mode keeps the 1665 period wording (*watch*, *parish*, *examiner*, *conduit*, *alms-house*, *Weariness*). Players who prefer plain modern English can switch to **Simple English** at any time in **Settings** (*5-day turn*, *local council*, *health inspector*, *water pump*, *charity shelter*, *Tiredness*)—the active room, ledger and dialogue update immediately without restarting the run.
- **Ledger page bounds:** Right-page footer buttons previously used a fixed top offset (`530`) and overflowed the bottom leather border in Large text. The right page now mirrors the left page’s margins (`40–570`), pins footer buttons inside the paper leaf, and expands footer-less pages (`Past entries`) to fill the leaf.
- **Centered Settings & modals:** Modal entrance animations previously tweened `global_position:y` on `CenterContainer` children, which could pin Settings to the top edge of the viewport. Entrances now animate container offsets with a 24 px margin, paired with crisp hollow unchecked boxes across Settings and rations.
- **Dialogue, spelling and logic fixes:** Turn 8 now preserves Pike’s and Thomas’s last-watch dialogue unless clearance was already held; Turn 4 adapts when Thomas’s fever never eased; Turn 7 references the late-September bill consistently; British spelling (`traveller`), typographic apostrophes (`’`) and uniform spacing are applied throughout; and clicking during the main-menu fade completes it immediately. See [ACCEPTANCE_TEST_REPORT.md](ACCEPTANCE_TEST_REPORT.md) for the updated automated test matrix.

<img src="docs/gameplay/starting-supplies-large.png" alt="Starting supplies ledger in Large text with symmetric left and right page buttons" width="49%"> <img src="docs/gameplay/settings-large.png" alt="Centered Settings panel in Large text showing the Old English and Simple English language switch" width="49%">

<img src="docs/gameplay/mending-ledger.png" alt="First ledger entry in default Old English" width="49%"> <img src="docs/gameplay/mending-ledger-simple.png" alt="The same first ledger entry switched live to Simple English" width="49%">

---

## Play

[Play Forty Days in your browser](https://ofeela.github.io/forty-days/).

### Run locally

1. Open `project.godot` in Godot **4.7.2** and press **F5** to run the project.
2. Choose **Start Game**. In the streets, move with **WASD**, the **arrow keys**, or by holding the **left mouse button**.
3. Open **Settings** for **Old English / Simple English**, Large Text, Reduce Motion and separate effects and ambience volume controls.

## Contributors

[oFeela](https://github.com/oFeela) · [VllyVlly](https://github.com/VllyVlly) · [karelhutajulu](https://github.com/karelhutajulu) · [g310v](https://github.com/g310v)

<sub>The CUHK-Shenzhen logo is from cuhk.edu.cn. The GEC2110 badge is a plain text badge made for this README.</sub>
