=============================================================================
 NKPatcher 1.2 (U36) - changes from NKPatcher 11 U04
 soilengreen and Claude (Anthropic) 2026-2027 - 2027-01-02
=============================================================================


-----------------------------------------------------------------------------
 1. SETTINGS FILE: E:\NKP12\nkpatcher.ini
-----------------------------------------------------------------------------
 * Read at boot, before anything is patched. Up to 8 KB of it is read.
 * Keys:
     LED, FAN, VIDEO (default / force 480p / VGA / auto), FLICKER,
     SHADOWC, HDD (F or F+G), UDMA, BIOSCHECK, DASH, DeUALBOOT, LED_DUALBOOT,
     DASH_DUALBOOT, IGR_DASH, IGR_GAME, IGR_FULL, REPEATMODE
 * Missing or bad values are taken from config.inc.
 * Paths with C: E: F: G: X: Y: Z: or \Device\..., 127 characters at most.
 * The file is not in the pack: NKPConfig (the on-console editor) writes
   it, complete and commented.


-----------------------------------------------------------------------------
 2. ORIGINAL BIOS CHECK
-----------------------------------------------------------------------------
 * The first thing at boot. The 1 MB flash is read the way EvoX backs it
   up, and its CRC32 is compared with the 9 Microsoft retail BIOSes
   (3944 to 5838).
 * Not an original BIOS (Cerbios, X2...): nothing is patched. NKPatcher
   only launches the dashboards, keeping the dual boot.
 * BIOSCHECK = 0 skips the check and always patches.


-----------------------------------------------------------------------------
 3. CCI SUPPORT (compressed ISO, Repackinator / Cerbios format)
-----------------------------------------------------------------------------
 * The virtual DVD drive mounts .cci images as well as ISO. Sectors are
   decompressed with LZ4 as they are read. Split images (name.1.cci,
   name.2.cci) work.
 * CCI reads run on their own kernel thread: requests are queued and
   completed later, so they also work when they come at raised IRQL
   (Frogger: Ancient Shadow froze at "Press Start" before).
 * Loader patch (PC .bat, or NKPConfig on the console): the Repackinator
   Hermes loader accepts .cci under NKPatcher. The original is kept as
   default.xbe.cerbios.


-----------------------------------------------------------------------------
 4. VIDEO FIXES
    (game patches in memory by Title ID; files on disk are never touched)
-----------------------------------------------------------------------------
 * REPEATMODE (U25, on by default)
   On a v1.6 Xbox some games in 480p (Serious Sam, Fable, Panzer Dragoon
   Orta...) showed a scrambled picture when started from a dashboard, and
   looked right after an IGR back to the game.
     Cause: the game asks for the same video mode both times. From the
            dashboard the kernel does a full mode change; after the IGR it
            takes its "same mode" short way.
     Fix:   AvSetDisplayMode is called twice with the same values; the
            second call takes the short way.
   Rocky5's "480p Game Loaders" are no longer needed. Tested with 480p and
   with 720p enabled, a 720p game and Kung Fu Chaos (no change).
 * VIDEO = 3, auto (U34)
   Some games ask for 480i even with 480p on in the dashboard, and look
   perfect when forced (Antz Extreme Racing, SpongeBob, Broken Sword,
   Catwoman, MetalDungeon, Family Guy, Hitman 2, Metal Slug 3, I-Ninja...).
   VIDEO = 3 forces 480p only if 480p is on in the dashboard (read from the
   EEPROM at boot); if not, nothing is forced. Only with the component
   (HDTV) cable: with the composite cable nothing is forced.
   Since U35 "480p auto" is the default, in config.inc and in NKPConfig.
 * Per-game flags in the patch table:
     GPF_NOFORCE   the game chooses its mode (no forced 480p)
     GPF_FULLMODE  the kernel always does the full mode change
                   (U35: it now finds the "current mode" of the kernel in
                   the 5838 kernel too; before, only in 5101. No game of
                   the table uses it now.)
     GPF_FIELD     "which field is shown" is asked to the video chip
 * Kung Fu Chaos (NTSC) in 480p (U31, U33)
   With the picture forced to 480p the menus were fine, but the fights
   showed a ghost image.
     Cause: when a fight starts the game calls its own "field mode"
            function: D3D Reset with a 640x240 back buffer and the FIELD
            flag. Its D3D then asks AvSetDisplayMode for half the line
            pitch, which in progressive gives the ghost image.
     Fix:   the game's two calls to that function now call its "frame
            mode" function (640x480, no FIELD), the one it uses for the
            menus. The game draws whole frames all the time.
   U33: the INTERLACED flag is also taken out of the video setup the
   game makes when it starts, so it chooses 480p by itself:
     VIDEO forced                         480p all the time
     not forced, 480p on in the dashboard 480p all the time
     not forced, no 480p in the dashboard 480i
   Fine in all three cases.
   Found by comparing the video registers of Cerbios 3.10 and NKPatcher
   with our VDump tool, and by reading the game's code; our own patch.
 * Fixed bugs:
     - the flicker filter was always on;
     - the Macrovision patch also cancelled MACROVISION_COMMIT;
     - the IGR hook changed the ECX and EDX registers;
     - VIDEO = 1 caused a reboot loop.
   All of them could corrupt the picture or stop the boot.
 * Kernel memory (U35)
   The patches that stay in the kernel go in memory NKPatcher adds right
   after it. The original NKPatcher used 2 pages (8 KB); with CCI 3 were
   needed. Now the buffer of the names of split images (1 KB) goes in a
   page of its own in low memory, and the patches fit in 2 pages again,
   like the original. If they ever go over, NASM stops with an error.
   (One v1.6 that failed with UnleashX - screensaver half dark, nothing
   launched after a while - was not NKPatcher: it booted its BIOS from a
   bank of its Pico modchip; booting from the board's own BIOS it is fine.)
 * The Warriors (5454009B), with 720p on in the dashboard
   Hangs at the end of the intro and in Extras > Trailer when it is
   launched from a dashboard that was in 720p (UnleashX, XBMC...). Also
   with M8, the original NKPatcher and Cerbios (2.4.2 and 3.10 show the
   trailer once). Fine from EvoX or behind the Rocky5 480p loaders: they
   leave their last picture saved for the next XBE (PersistDisplay) and
   the game needs it. Nothing to do in NKPatcher: VideoFix (NKPConfig
   2.23, VIDEO FIX) does the same in front of the game.


-----------------------------------------------------------------------------
 5. HARD DISK SPEED: UDMA (U26, AUTO in U36)
-----------------------------------------------------------------------------
 * UDMA = 2 (default): the kernel's UDMA 2 (33 MB/s), nothing is done.
   UDMA = 3 / 4 / 5: UDMA 44 / 66 / 100 MB/s for the hard disk, if the
   disk has it (otherwise the highest mode it has).
   UDMA = AUTO (U36): the highest UDMA of the disk (up to 5) only if the
   disk reports an 80-wire cable (IDENTIFY word 93, bit 13; the cable
   check is Rocky5's). With a 40-wire cable it stays at UDMA 2. If word
   93 is not valid the cable can't be known and it goes up anyway.
 * The kernel sets the UDMA mode only in its INIT code and never again
   (checked in the 5101 and 5838 kernels), so NKPatcher sets it once at
   every cold boot: IDENTIFY, SET FEATURES (transfer mode, and keep it
   after a soft reset) and the UDMA timing register of the MCPX IDE
   controller. If the disk says no, nothing is changed.
 * Only with the tray closed at boot: booting with the tray open always
   keeps UDMA 2, to fix a bad setting with NKPConfig.
 * UDMA 3 or more needs an 80-wire cable. With the original 40-wire cable
   it can damage the data on the disk. UDMA 3 / 4 / 5 don't check the
   cable; AUTO does.


-----------------------------------------------------------------------------
 6. IN-GAME RESET (configured like Cerbios)
-----------------------------------------------------------------------------
 * Three button combinations, set in the ini:
     IGR_DASH  quick reboot to the dashboard
     IGR_GAME  quick reboot to the running game
     IGR_FULL  full reboot


-----------------------------------------------------------------------------
 7. DASHBOARDS AND BOOT
-----------------------------------------------------------------------------
 * Three normal dashboards, three with the tray open (dual boot) and three
   rescue dashboards with their own LED colour. The first one that exists
   is launched.
 * CLOCK_MIN (01/01/2027): if the clock is before that date, it is moved
   forward to it.
 * ernie.asm: list of fallback dashboards (C:\xodash\bypass.xbe,
   C:\rescuedash\default.xbe, E:\tdata\rescuedash\default.xbe, the first
   one found); clock from 01/01/2027 to 31/12/2039.


-----------------------------------------------------------------------------
 8. REMOVED
-----------------------------------------------------------------------------
 * Runtime config, PATCH_BACK, Xbox Live block, virtual EEPROM, tri boot,
   king boot, clock.xbe check and the old .bin settings files.


-----------------------------------------------------------------------------
 9. DEBUG OPTIONS (compile time, for tests only)
-----------------------------------------------------------------------------
   CCI_DEBUG_LOG  cci_log.txt, ring buffer of the CCI activity
   GAME_DEBUG     video_log.txt: every XBE started, every AvSetDisplayMode
                  call and every XC_VIDEO read
   KERNEL_DUMP    saves the kernel in memory to the disk
   DEBUG_LED      shows the boot progress with the LED


-----------------------------------------------------------------------------
 10. BUILD
-----------------------------------------------------------------------------
 * NASM 0.98 (make_nkp12.bat); every short / near jump is checked.
 * Output: evoxdash.xbe (habibi signed). XBE title: NKP-V12_U36.


-----------------------------------------------------------------------------
 11. CREDITS
-----------------------------------------------------------------------------
   rmenhal                 NKPatcher, UDE / UXE / NDURE exploits
   Team EvolutionX         EvoX, M7, M8+, BIOS backup method
   oz_paulb                LBA48
   Xman954                 NKPatcher 1.1
   DUS
   Team Cerbios            IGR config, Macrovision,
                           GPF_FULLMODE / GPF_FIELD ideas
   Team Resurgent          CCI and the Hermes loader
   Yann Collet             LZ4
   XBpartitioner, Phoenix Bios Loader
   Rocky5 (XBMC4Gamers)    the "480p Game Loaders", the clue that led
                           to REPEATMODE, the 40 / 80-wire cable check
                           of UDMA = AUTO
   Sifaw99                 the first Kung Fu Chaos 480p patch, the
                           starting point of the fix
   soilengreen and Claude (Anthropic)   NKPatcher 1.2 (2026-2027)

=============================================================================
