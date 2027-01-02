%ifndef CONFIG_INC
%define CONFIG_INC
;;; --------------------------------
;;; Configuration file for NKPatcher 1.2
;;; NKPatcher 1.2 - soilengreen and Claude (Anthropic) 2026-2027
;;; --------------------------------
;;;---------------------------------------------------------------------------
;;;
%define ORANGE       	00FFh      ; ----------------
%define ORANGE_BLINK	0077h      ;
%define ORANGE_BLIP	0011h      ;
%define RED         	00F0h      ;  YOU CAN
%define RED_BLINK    	0070h      ;      ADD YOUR
%define RED_BLIP    	0010h      ;      OWN
%define GREEN       	000Fh      ;
%define GREEN_BLINK 	0007h      ; 
%define GREEN_BLIP 	0001h      ;
%define CYCLE       	00EBh      ; R,O,G,O
%define CYCLE_BLINK     0063h      ; R,O,G,Off
%define RED_GREEN_FAST  00A5h      ; R,G,R,G (fast)
%define LED_OFF      	0000h      ; ----------------
;;;---------------------------------------------------------------------------
%define NKP_LED_COLOR		GREEN      ; < CHANGE IT HERE
%define ALTDASH_LED_COLOR	ORANGE     ; < CHANGE IT HERE
%define RESCUE_LED_COLOR	RED_GREEN_FAST ; < CHANGE IT HERE (dash not found,
				    ;   trying the next ones / rescue dashes)
;;;---------------------------------------------------------------------------
;;; DEBUG_LED = (testing only) the LED shows how far NKPatcher gets:
;;;   red = start, green blink = clock done / reading BIOS,
;;;   orange blink = original BIOS, green fast = not original BIOS
;;;   (only the dashes are launched), red blink = tray loop,
;;;   NKP color = patching, R,O,G,O cycle = done
;;;---------------------------------------------------------------------------
;%define DEBUG_LED
;;;---------------------------------------------------------------------------
;;; CCI_SUPPORT = the virtual DVD (CdRom1) can also mount CCI images
;;;   (compressed ISO, Repackinator). Comment it to leave only ISO images,
;;;   like the original NKPatcher. The CCI loader (default.xbe of each game)
;;;   must be patched with parchear_loader_cci.bat.
;;;---------------------------------------------------------------------------
%define CCI_SUPPORT
;;;---------------------------------------------------------------------------
;;; GAME_PATCHES = small patches applied in memory to some games (table in
;;;   gamepatch.asm), with any VIDEO value. (U14: the table is empty and the
;;;   option is off; Kung Fu Chaos was really broken by the IGR hook, fixed.)
;;;---------------------------------------------------------------------------
%define GAME_PATCHES
;;;---------------------------------------------------------------------------
;;; GAME_DEBUG = (testing only, needs GAME_PATCHES) writes to NKP12_DIR +
;;;   GAME_LOG_FILE every XBE started (Title ID), every read of the video
;;;   settings (XC_VIDEO) and every AvSetDisplayMode call made by a game
;;;   (at most 400 lines per boot). [n] at the start of each line = IRQL.
;;;   LED: ORANGE = a game of the table that is not forced has started,
;;;   RED = the 480p tick has been hidden from that game.
;;;---------------------------------------------------------------------------
;%define GAME_DEBUG
;;;---------------------------------------------------------------------------
;;; KERNEL_DUMP = (testing only) at boot, before any patch, writes the kernel
;;;   that is in memory to NKP12_DIR + 'kernel_NNNN.bin' (NNNN = kernel
;;;   version). Pages that are not in memory (INIT) are written as zeros.
;;;   Only once: if the file is already there nothing is done.
;;;---------------------------------------------------------------------------
;%define KERNEL_DUMP
;;;---------------------------------------------------------------------------
;;; CCI_DEBUG_LOG = (testing only, needs CCI_SUPPORT) the virtual DVD writes
;;;   what it does to NKP12_DIR + CCI_LOG_FILE: mounting, CCI header, IOCTLs,
;;;   reads and errors (adds lines at the end, at most 400 per boot).
;;;   [n] at the start of each line = IRQL.
;;;---------------------------------------------------------------------------
;%define CCI_DEBUG_LOG
;;;---------------------------------------------------------------------------
;;; set fan speed with NKP modes only (if omitted then no fan speed change)
%define FAN_SPEED    10	; < CHANGE IT HERE ( % fan speed / 2 ) 10-50
				;   (nkpatcher.ini FAN = 20-100 % or DEFAULT = 20 %)
;;;---------------------------------------------------------------------------
;;; BIOS check (1.2 U20): 1 = check that the BIOS is an original Microsoft
;;;   one (CRC32 of the flash); if not, nothing is patched and only the dash
;;;   is started. 0 = do not check (the kernel is always patched: with a
;;;   hacked BIOS the console will not boot). BIOSCHECK in nkpatcher.ini
;;;   changes it.
%define BIOS_CHECK	1
;;;---------------------------------------------------------------------------
;;; REPEAT_MODE (1.2 U25, needs GAME_PATCHES): 1 = every AvSetDisplayMode is
;;;   done twice with the same values (the second one is "same mode"). Fixes
;;;   the scrambled picture of some games in 480p on a v1.6 Xbox (Serious
;;;   Sam, Fable, Panzer Dragoon Orta...) without the "480p Game Loaders".
;;;   REPEATMODE in nkpatcher.ini changes it.
%define REPEAT_MODE	1
;;;---------------------------------------------------------------------------
;;; UDMA_MODE (1.2 U26): UDMA of the hard disk. 2 = the kernel's (UDMA 2,
;;;   33 MB/s, nothing is done). 3 / 4 / 5 = UDMA 3 / 4 / 5 (44 / 66 / 100
;;;   MB/s), only if the disk has it and the tray is closed at boot (tray
;;;   open = always UDMA 2). UDMA 3 or more needs an 80-wire cable: with the
;;;   original 40-wire cable it can damage the data on the disk.
;;;   UDMA in nkpatcher.ini changes it.
;;;   1.2 U36: UDMA_AUTO (UDMA = AUTO in nkpatcher.ini): the highest UDMA of
;;;   the disk (up to 5) only if the disk says it sees an 80-wire cable
;;;   (IDENTIFY word 93 bit 13, Rocky5's check); with a 40-wire cable UDMA 2
;;;   stays. If word 93 is not valid it can't tell, and goes up anyway.
%define UDMA_AUTO	6		; (value of UDMA_MODE for AUTO)
%define UDMA_MODE	2
;;;---------------------------------------------------------------------------
;;; tray boot enable (dual boot)
%define TRAY_BOOT 
;;; close the tray at boot (also after tray booting the open dash)
%define	CLOSE_TRAY_ALLWAYS  
;;;---------------------------------------------------------------------------
;;;   drive letters (used in all the paths below)
;;;   DRIVE_C_REAL = real C drive, takes its number from ACTUAL_C_DRIVE
;;;                  (defined below, after ACTUAL_C_DRIVE, 1 to 19)
;;;---------------------------------------------------------------------------
%define DRIVE_C		'\Device\Harddisk0\Partition2\'
%define DRIVE_E		'\Device\Harddisk0\Partition1\'
%define DRIVE_F		'\Device\Harddisk0\Partition6\'
%define DRIVE_G		'\Device\Harddisk0\Partition7\'
%define DRIVE_X		'\Device\Harddisk0\Partition3\'
%define DRIVE_Y		'\Device\Harddisk0\Partition4\'
%define DRIVE_Z		'\Device\Harddisk0\Partition5\'
;;;---------------------------------------------------------------------------
;;;   default Dashboard path (and tray boot closed)
;;;---------------------------------------------------------------------------
%define DASHBOARD_PATH	DRIVE_E,'dashboards\unleashx\default.xbe'
%define DB_PATH2 	DRIVE_E,'dashboards\evox\default.xbe'
%define DB_PATH3 	DRIVE_E,'apps\nkpconfig\default.xbe'
;;;---------------------------------------------------------------------------
;;;   Dashboard path for tray OPEN dash when using dual boot
;;;---------------------------------------------------------------------------
;;;   tray OPEN dash (always booted with all NKP options)
;;;   tried in this order: OPEN_PATH, OPEN_PATH2, OPEN_PATH3
;;;
%define OPEN_PATH      	DRIVE_E,'dashboards\evox\default.xbe'
%define OPEN_PATH2     	DRIVE_E,'dashboards\unleashx\default.xbe'
%define OPEN_PATH3     	DRIVE_E,'apps\nkpconfig\default.xbe'
;;;---------------------------------------------------------------------------
;;;   rescue dash paths (tried in this order if no dash above is found)
;;;---------------------------------------------------------------------------
%define RESCUE_DASH1	DRIVE_C_REAL,'rescuedash\default.xbe'
%define RESCUE_DASH2	DRIVE_C,'rescuedash\default.xbe'
%define RESCUE_DASH3	DRIVE_E,'tdata\rescuedash\default.xbe'
;;;---------------------------------------------------------------------------
;;;   NKP12 files: folder (NKP12_DIR, must end with \) + file names
;;;
;;; CFG_FILE = text file read at boot (NKP12_DIR + CFG_FILE): LED, FAN,
;;;            VIDEO, FLICKER, SHADOWC, DASH, DUALBOOT, LED_DUALBOOT and
;;;            DASH_DUALBOOT. What is not
;;;            there (or not valid) keeps the values of this file.
;;;            See nkpatcher.ini (example) and nkpcfg.asm.
;;;---------------------------------------------------------------------------
%define NKP12_DIR	 DRIVE_E,'NKP12\'
%define CFG_FILE	 'nkpatcher.ini'
%define CCI_LOG_FILE	 'cci_log.txt'
%define GAME_LOG_FILE	 'video_log.txt'
;;;---------------------------------------------------------------------------
;;;   clock: if the clock is older than this date
;;;   it is set to this date (00:00:00)
;;;   comment CLOCK_MIN to disable it
;;;---------------------------------------------------------------------------
%define CLOCK_MIN
%define CLOCK_MIN_YEAR	2027
%define CLOCK_MIN_MONTH	1
%define CLOCK_MIN_DAY	1
;;;---------------------------------------------------------------------------
;;; VIDEO patches: 
;;; 
;;; VIDEO_FORCE_RGB = Patches kernel to output RGsB video signal (RGB with
;;;           sync on green) if HDTV AV pack is detected. Intended for
;;;           connecting the Xbox to VGA monitor. Connect AV pack Y output
;;;           to monitor green input, Cr to monitor red input and Cb to
;;;           monitor blue input. The monitor must support sync on green.
;;;
;;; VIDEO_FORCE_PROGRESSIVE = Patches kernel to convert 480i video modes to
;;;           480p if HDTV AV pack is detected. Note that when using HDTV AV
;;;           pack, progressive scan video output will be forced even if 480p
;;;           video support is disabled in msdash.
;;; 
;;; VIDEO_AUTO = (1.2 U34, with VIDEO_FORCE_PROGRESSIVE) the forcing is kept
;;;           only if 480p video support is enabled in the dashboard (read
;;;           from the EEPROM at boot). nkpatcher.ini: VIDEO = 3.
;;;
;;; 1.2 U35: "480p auto" by default (VIDEO_FORCE_PROGRESSIVE + VIDEO_AUTO,
;;; nkpatcher.ini VIDEO = 3), the same default as NKPConfig 2.22. For
;;; VIDEO = 0 (default) comment out both.

;%define VIDEO_FORCE_RGB
%define VIDEO_FORCE_PROGRESSIVE
%define VIDEO_AUTO

;;; Flicker Filter Patch (interlaced video only)
;;;
;;; When enabled any call to set the flicker filter value will be
;;; replaced by a call with the value FLICKER_FILTER_VALUE.
;;;
;;; Takes values in the range 0 (off) to 5 (max filter).
;;;
;;; Flicker filter patching is not enabled by default.

;%define FLICKER_FILTER
;%define FLICKER_FILTER_VALUE 2

;;; --------------------------------------------------------------------------
;;; Configuration for nkpatcher
;;; --------------------------------------------------------------------------
;;;
;;; Reset-on-eject behaviour:	
;;;
;;; EJECT_FIX = Never reset on eject.
;;; CD_DVD_ALWAYS_ROE = Always reset on eject for CD/DVD loaded XBEs, never
;;;                     reset on eject for hard disk loaded XBEs.
;;;
;;; Default is to never reset on eject for hard disk loaded XBEs, but reset
;;; on eject CD/DVD loaded XBEs based on the ROE flag in the XBE header.

%define EJECT_FIX
; %define CD_DVD_ALWAYS_ROE

	
;;; Automatic game region settings:
;;;
;;; GAME_REGION_AUTO = Set game region automatically based on the game region
;;;                    field in XBE header. Since the header may have several
;;;                    regions enabled there's a choice to be made. First
;;;                    tried is the game region from EEPROM, then the primary
;;;                    through tertiary regions below.
;;; GAME_REGION_IGNORE_REAL = Ignore the region stored in EEPROM and only
;;;                           use primary through tertiary regions below.
;;;
;;; Default is to use only the game region stored in the EEPROM and not
;;; change it.

%define GAME_REGION_AUTO
; %define GAME_REGION_IGNORE_REAL
	
%ifdef GAME_REGION_AUTO

;;; Game regions:
;;; 
;;; 1 = North America
;;; 2 = Japan
;;; 4 = Rest of world

%define GAME_REGION_PRIMARY	1
%define GAME_REGION_SECONDARY	4
%define GAME_REGION_TERTIARY	2

%endif	; GAME_REGION_AUTO

;;; In-Game Reset settings:	
;;;
;;; IGR = Enable IGR code
;;;
;;; 1.2 U12: three combos, like Cerbios, set in nkpatcher.ini (one hex
;;; digit per button: A 0, B 1, X 2, Y 3, BLACK 4, WHITE 5, L-TRIGGER 6,
;;; R-TRIGGER 7, UP 8, DOWN 9, LEFT A, RIGHT B, START C, BACK D, L-THUMB E,
;;; R-THUMB F; OFF = not used):
;;;	IGR_DASH = 67CD  triggers+start+back   quick reboot to the dashboard
;;;	IGR_GAME = 467C  black+triggers+start  quick reboot to the running game
;;;	IGR_FULL = 467D  black+triggers+back   full reboot of the console
;;; (IGR_TO_DASHBOARD and IGR_FULL_REBOOT are gone.)
;;;
;;; IGR_MASTER_PORT #port_number = Only allow IGR from pad port #port_number,
;;;                                where #port_number is 0-3 (0 the left-most
;;;                                port, 3 the right-most.)
;;;
;;; IGR is not enabled by default.

%define IGR
%define IGR_MASK_DASH	30C0h		; 67CD (default if not in nkpatcher.ini)
%define IGR_MASK_GAME	10D0h		; 467C
%define IGR_MASK_FULL	20D0h		; 467D
; %define IGR_MASTER_PORT 0

;;; Virtual/Shadow C drive:
;;;
;;; VIRTUAL_C_DRIVE #part_num = Enable virtual C drive. Access to the partition
;;;                   number #part_num will be redirected to file VIRTUAL_C_PATH,
;;;                   which must be an image of a raw FATX file system. Note that
;;;                   the usual C drive partition number is 2. However, you
;;;                   could replace any drive with a virtual drive. The feature
;;;                   name "virtual C" is thus a bit misleading, although there's
;;;                   not much point virtualizing any other drive.
;;;
;;; ACTUAL_C_DRIVE #part_num = Make the actual C drive appear as
;;;                            partition #part_num. This requires LBA48 patches
;;;                            enabled.
;;;
;;; Not enabled by default.

%define VIRTUAL_C_DRIVE 2
%define ACTUAL_C_DRIVE 16
;;; real C drive path, built from ACTUAL_C_DRIVE (one or two digits)
%ifdef ACTUAL_C_DRIVE
%if ACTUAL_C_DRIVE > 19
%error "ACTUAL_C_DRIVE must be 1 to 19"
%elif ACTUAL_C_DRIVE > 9
%define DRIVE_C_REAL	'\Device\Harddisk0\Partition','1',ACTUAL_C_DRIVE-10+30h,'\'
%else
%define DRIVE_C_REAL	'\Device\Harddisk0\Partition',ACTUAL_C_DRIVE+30h,'\'
%endif
%endif
%define VIRTUAL_C_PATH DRIVE_C_REAL,'shadowC\shadowc.img'

;;; Virtual CD/DVD drive:
;;;
;;; VIRTUAL_CDROM_DRIVE = Enable virtual C drive. This will create a virtual
;;;			device \Device\CdRom1 and link it to \Device\CdRom0
;;;			when an ISO image is attached to CdRom1 (through a system
;;;			call.)
;;;
;;; Not enabled by default.

%define VIRTUAL_CDROM_DRIVE

;;; 48-bit Logical Block Addressing and partition table settings:
;;;
;;; LBA48 = Enable. Allows use of disk space beyond 137 GB. Only 32 bits are
;;;         actually used so maximum used disk size is now 2 TB.
;;;
;;; PARTITION_METHOD #method_num = Select partitioning scheme,
;;;         where #method_num is:
;;;         0, for only standard Xbox partitions i.e. no F or G drives
;;;         1, for partition 6 (F drive) takes rest of the drive (after standard)
;;;         2, for partition 6 takes up to 137 GB, partition 7 (G drive) rest
;;;         3, for partition 6 takes up to 137 GB, no partition 7
;;;
;;; Note that method 1 results in ".06 bios" and method 2 in ".67 bios".
;;;
;;; IGNORE_HD_PARTITION_TABLE = Don't use harddisk partition table even if it
;;;                             exists (on the first sector of the drive).
;;;
;;; LBA48 and partition table not enabled by default.

%define LBA48

;%define PARTITION_METHOD 0
%define PARTITION_METHOD 1
;%define PARTITION_METHOD 2
;%define PARTITION_METHOD 3

; %define IGNORE_HD_PARTITION_TABLE

;;; nkpatcher Xbox application reboot behaviour after patching has been done:
;;; 
;;; BOOT_DASH_ONLY = Don't boot DVD.
;;; NORMAL_BOOT_ALWAYS = Always boot first DVD then dashboard.
;;; 
;;; default is to boot DVD first, unless doing IGR to dash.

;%define BOOT_DASH_ONLY
%define NORMAL_BOOT_ALWAYS

;;; --------------------------------------------------------------------------
;;; Configuration end
;;; --------------------------------------------------------------------------

%endif ; CONFIG_INC
