# SourceForge Allura Wiki Publish Plan

Publish pages **in the exact order below** only after Daz approves the local drafts in `wiki/`, so no link on `Home` or `Command-Reference` ever points to a missing page:

1. Leaf Manual Pages (18 pages):
   - `Installation` (`wiki/Installation.md`)
   - `Bugalugs_Online` (`wiki/Bugalugs-Online.md`)
   - `Revenant_Agent` (`wiki/Revenant-Agent.md`)
   - `Voice` (`wiki/Voice.md`)
   - `Packs` (`wiki/Packs.md`)
   - `Electronics_Bench` (`wiki/Electronics-Bench.md`)
   - `Amateur_Radio_Suite` (`wiki/Amateur-Radio-Suite.md`)
   - `Master_Mechanic_Suite` (`wiki/Master-Mechanic-Suite.md`)
   - `Health_and_Security` (`wiki/Health-and-Security.md`)
   - `Models` (`wiki/Models.md`)
   - `Field_Tools` (`wiki/Field-Tools.md`)
   - `Accessibility` (`wiki/Accessibility.md`)
   - `Backup_and_Rescue` (`wiki/Backup-and-Rescue.md`)
   - `Updates_and_Rollback` (`wiki/Updates-and-Rollback.md`)
   - `Privacy` (`wiki/Privacy.md`)
   - `Desktop` (`wiki/Desktop.md`)
   - `Troubleshooting` (`wiki/Troubleshooting.md`)
   - `FAQ` (`wiki/FAQ.md`)
2. Legacy Redirect / Sync Pages (2 pages):
   - `Agent_Stack` (`wiki/Agent-Stack.md`)
   - `OTA_Updater` (`wiki/OTA-Updater.md`)
3. Master Index (1 page):
   - `Command_Reference` (`wiki/Command-Reference.md`)
4. Landing Page (LAST):
   - `Home` (`wiki/Home.md`) - only after ISO upload & mirror checksum verification pass.

---

## Automated Allura Link Conversion & Click-Test Gate

GitHub local drafts use `./Page-Name.md` links (e.g. `./Installation.md`, `./Bugalugs-Online.md`, `./Command-Reference.md`) so links work in the repository. **Before uploading any page to SourceForge Allura**, convert every internal link automatically to Allura wiki page names (`Page_Name` with underscores and no `.md` suffix, e.g. `[Installation](Installation)`, `[Bugalugs Online](Bugalugs_Online)`, `[Command Reference](Command_Reference)`), then **click-test every internal link** on SourceForge to verify zero 404s.
