--------------------
NKPatcher 1.2 - U36
  soilengreen and Claude (Anthropic) 2026-2027
  (basado en NKPatcher 11 Unofficial, version recortada U05)
  Todos los cambios desde la 11 U04, ordenados: CAMBIOS_1.1U04_a_1.2.txt
--------------------
CREDITS
--------------------
 * rmenhal (2004, GPL v2): the original NKPatcher (kernel patches, ISO and
   ShadowC drivers, original IGR, kernel expansion), and the UDE, UDE2,
   UXE and ndure exploits (ernie.xtf).
 * Team EvolutionX: Complex !Loader 4034 / EvoX 2.2 BIOS and EvoX M7
   patches (where the first NKPatcher patches came from, as rmenhal wrote),
   the EvoX BIOS backup method used by the original-BIOS check, and the
   M8+ BIOS (Macrovision only on option 1).
 * Paul Bartholomew (oz_paulb) (2003, GPL): LBA48 support, adapted for
   NKPatcher by rmenhal.
 * Xman954: NKPatcher 1.1 (new startup nkp_top, LED, fan, progressive /
   VGA video, flicker filter, dual boot, LED and fan in the IGR).
 * DUS: thanks in nkp_top.asm.
 * Team Cerbios: the IGR configuration (IGR_DASH / IGR_GAME / IGR_FULL, one
   hex digit per button), Macrovision only on option 1, and the ideas of
   GPF_FULLMODE / GPF_FIELD in gamepatch.asm (Cerbios 2.4.2).
 * Team Resurgent (Repackinator / XboxToolkit): the CCI format and the
   Hermes loader (attach.xbe) changed by the CCI loader patcher.
 * Yann Collet: the LZ4 format (the decompressor in lz4dec.asm is new, the
   format is his).
 * XBpartitioner: version 3 of the partition table expected by LBA48.
 * Phoenix Bios Loader (Phoenix group, later modified by others): kept
   working by the code segment expansion of NKPatcher (xboxapp.asm).
 * Rocky5 (XBMC4Gamers): the "480p Game Loaders" (CDX / EvoX / PD1), the
   clue that led to REPEATMODE (the scrambled picture of some games in
   480p on a v1.6 Xbox); the 40 / 80-wire cable check of UDMA = AUTO.
 * Sifaw99: the first Kung Fu Chaos 480p patch (menus in 480p), the
   starting point of the Kung Fu Chaos fix.
 * soilengreen and Claude (Anthropic) (2026-2027): NKPatcher 1.2.

 If any credit is missing or wrong, please accept my apologies and let me
 know so I can correct it.
--------------------
Version 1.2 U36 - 2027-01-02

 * UDMA = AUTO (nuevo; por defecto sigue UDMA 2): el UDMA mas alto del
   disco (hasta 5) solo si el disco dice que ve un cable de 80 hilos
   (IDENTIFY, palabra 93 bit 13). Con cable de 40 hilos se queda en
   UDMA 2. Si la palabra 93 no es valida no se puede saber y sube igual.
   La comprobacion del cable es de Rocky5. UDMA 3 / 4 / 5 como antes (sin
   comprobar el cable). Con la bandeja abierta, siempre UDMA 2.
 * Titulo del XBE NKP-V12_U36.

--------------------
Version 1.2 U35 (definitiva)

 * La U35b como version buena (probada en tres v1.6 y en una 1.0).
 * VIDEO por defecto: 480p auto (config.inc: VIDEO_FORCE_PROGRESSIVE +
   VIDEO_AUTO; nkpatcher.ini VIDEO = 3), igual que NKPConfig 2.22.
 * ARREGLADO: GPF_FULLMODE no hacia nada en el kernel 5838. La variable
   del "modo actual" se buscaba en AvSetDisplayMode con el patron
   shr eax,3 / cmp [x],ebx (5101); en el 5838 es cmp [x],ecx. Ahora vale
   cualquier registro (comprobado con los kernels 5101 y 5838). Ningun
   juego de la tabla lo usa ahora.
 * (2027-01-01) Creditos: soilengreen and Claude (Anthropic) 2026-2027.
   Fecha minima del reloj: 01/01/2027 en config.inc (CLOCK_MIN) y en
   ernie.asm (hasta nueva orden no se cambia).
 * (2027-01-01) ernie.asm: fecha maxima del reloj 31/12/2039 (antes
   31/12/2099).
 * (2027-01-01) ernie.asm del pack: el tuyo, con tus rutas (C:\xodash\
   bypass.xbe, C:\rescuedash\default.xbe, E:\tdata\rescuedash\
   default.xbe) y los comentarios de cada ruta corregidos.
 * Titulo del XBE NKP-V12_U35.

--------------------
Version 1.2 U35b (prueba)

 * La U35 no lanzaba nada: la pagina del bufer slice_filenames se pedia
   sin limite y el kernel la daba en lo mas alto de la memoria, donde D3D
   necesita sus reservas. Ahora se pide en memoria baja, entre 512 KB y
   1 MB, lejos del kernel y de su memoria anadida.
 * Titulo del XBE NKP-V12_U35B.

--------------------
Version 1.2 U35 (primera prueba)

 * ARREGLADO: con UnleashX el salvapantallas no oscurecia al entrar, al
   salir la imagen se quedaba medio oscura y despues todo lo que se
   lanzaba (juegos, apps, IGR al dash) se quedaba en negro y colgado.
 * Causa: los parches que se quedan en el kernel van en una memoria que
   NKPatcher anade justo detras de el. El NKPatcher original usaba 2
   paginas (8 KB); con el CCI hacian falta 3, y algo del sistema escribe
   en la 3a pagina (direccion fisica 3F000h en los kernels 5101 y
   5838): ahi caian los ganchos de video de GAME_PATCHES y se
   estropeaban. Pasaba desde que se anadio el CCI (1.1 U05C).
 * Arreglo: el bufer de los nombres de las imagenes partidas
   (slice_filenames, 1 KB) va ahora en una pagina propia, reservada al
   arrancar y conservada en los reinicios rapidos. Los parches del kernel
   vuelven a caber en 2 paginas, con CCI (quedan unos 360 bytes libres).
 * Si alguna vez los parches pasan de 2 paginas, NASM da error al
   compilar ("expansion of the kernel over 2 pages").
 * Encontrado con las pruebas U34T, U34G, U34I, U34N y U34C.
 * Titulo del XBE NKP-V12_U35.

--------------------
Version 1.2 U34

 * VIDEO = 3 (AUTO) en nkpatcher.ini: fuerza 480p (como VIDEO = 1) solo
   si el 480p esta marcado en el dashboard. NKPatcher lo lee de la EEPROM
   al arrancar (XC_VIDEO, flag XC_VIDEO_FLAGS_HDTV_480p). Si no esta
   marcado, o no se puede leer, no fuerza nada (como VIDEO = 0). Hace
   falta cable de componentes, como en VIDEO = 1.
 * Para los juegos que piden 480i aunque el 480p este marcado en el
   dashboard (y forzados se ven bien): Antz Extreme Racing, SpongeBob
   SquarePants, Broken Sword: The Sleeping Dragon, Catwoman, MetalDungeon,
   Family Guy, Hitman 2, Metal Slug 3, I-Ninja...
 * GPF_NOFORCE se sigue respetando. Kung Fu Chaos va bien forzado (U33).
 * Valor por defecto (sin nkpatcher.ini o sin la clave VIDEO): default
   (VIDEO = 0), igual que en NKPConfig 2.22. Para 480p auto por defecto,
   activar VIDEO_FORCE_PROGRESSIVE y VIDEO_AUTO en config.inc.
 * Nueva importacion del kernel: ExQueryNonVolatileSetting.
 * Si se cambia la marca de 480p en el dashboard, vale desde el siguiente
   arranque.
 * Titulo del XBE NKP-V12_U34.

--------------------
Version 1.2 U33

 * Kung Fu Chaos: el arreglo de la U31 (combates en "modo imagen") mas el
   parche de 0C652Dh probado en la U32: el juego elige 480p el solo.
     VIDEO forzado                      -> 480p todo el rato
     sin forzar, 480p marcado en el dash -> 480p todo el rato
     sin forzar, sin 480p en el dash     -> 480i
   Todo perfecto en las tres pruebas.
 * El parche de 0C652Dh (el byte del antiguo parche del default.xbe) ya se
   probo en la U03-U04 y se quito en la U05: sin el arreglo de los
   combates solo funcionaba con Cerbios debajo.
 * GAME_DEBUG desactivado. Titulo del XBE NKP-V12_U33.

--------------------
Version 1.2 U32 (prueba, con GAME_DEBUG)

 * Kung Fu Chaos: ademas del arreglo de la U31, se quita el flag de
   entrelazado (20h) en 0C652Dh, la configuracion de video que prepara el
   juego al arrancar (el byte del antiguo parche del default.xbe, que solo
   funcionaba con Cerbios, y el primer sitio de Sifaw99). Con la U31 el
   juego ya no pasa a "modo campos" en los combates, asi que deberia
   elegir 480p el solo (sin forzar) con 480p marcado en el dashboard.
 * Se comprueban los 8 bytes antes de parchear.
 * GAME_DEBUG activado. Titulo del XBE NKP-V12_U32.

--------------------
Version 1.2 U31

 * Kung Fu Chaos (NTSC, 4D530031) ARREGLADO: en 480p forzado se ve bien y
   en 480p todo el rato, tambien en los combates. Sin forzar, 480i bien.
 * Causa: al empezar el combate el juego llama a su funcion de "modo
   campos" (0C6E30h): D3D Reset con un back buffer de 640x240 y el flag
   FIELD; su D3D pide entonces AvSetDisplayMode con la mitad del pitch
   (500h en vez de A00h). En progresivo eso daba la imagen fantasma.
 * Parche en memoria (GAME_PATCHES): las dos llamadas a esa funcion
   (15DF0Fh y 15DF69h) llaman a la de "modo imagen" (0C6C30h, 640x480 sin
   FIELD), la misma que usa el juego en los menus. Se comprueban los 11
   bytes de cada sitio. Kung Fu Chaos ya no lleva GPF_NOFORCE. Codigo
   nuestro.
 * Pruebas que llevaron hasta aqui (no publicadas): U27 (parche de
   Sifaw99: menus en 480p, combates en 480i), U28 (pitch entero en
   patchvideoprogr: media pantalla), U29 (descartada, colgaba), U30 (el
   parche bueno). VDump 1.0 (registros de video de Cerbios 3.10 y de
   NKPatcher) para comparar.
 * patchvideoprogr igual que en la U26 (sin el arreglo de pitch de la
   U28) y GAME_DEBUG desactivado.
 * Creditos: Sifaw99, por el primer parche de Kung Fu Chaos (el punto de
   partida).
 * Titulo del XBE NKP-V12_U31.

--------------------
Version 1.2 U26

 * Creditos: Rocky5 (XBMC4Gamers), por los "480p Game Loaders", la pista
   de REPEATMODE.
 * NUEVO: UDMA en nkpatcher.ini (y UDMA_MODE en config.inc), 2 por defecto.
   2 = el del kernel (UDMA 2, 33 MB/s): no se toca nada. 3 / 4 / 5 = UDMA 3
   / 4 / 5 (44 / 66 / 100 MB/s) para el disco duro (maestro primario).
 * Solo con BIOS original (o BIOSCHECK = 0) y con la bandeja CERRADA al
   arrancar. Arrancando con la bandeja abierta siempre se queda en UDMA 2,
   haya lo que haya en el ini (para poder corregirlo con NKPConfig).
 * El kernel solo pone el modo UDMA en su codigo INIT (se borra tras
   arrancar; visto en el volcado del 5101) y nunca mas, asi que NKPatcher
   lo pone una vez en cada arranque en frio:
     1. IDENTIFY DEVICE: si el disco no tiene el modo pedido, el mas alto
        que tenga (si solo llega a UDMA 2, nada).
     2. SET FEATURES 03h = 40h + modo. Si el disco dice que no, no se
        cambia nada mas (sigue en UDMA 2).
     3. SET FEATURES 66h: que lo mantenga tras un reset del canal (el
        kernel lo resetea tras un error y no vuelve a poner el modo).
     4. Controlador IDE del MCPX (PCI 0:9.0), registro 63h: C4h / C5h /
        C6h (como el driver nForce de Linux).
   Con las interrupciones cortadas y nIEN puesto; el DVD no se toca.
 * CUIDADO: UDMA 3 o mas necesita un cable de 80 hilos. Con el cable
   original de 40 hilos puede estropear los datos del disco aunque el
   disco diga que tiene ese modo (la Xbox no puede saber que cable hay).
 * Comprobado en emulador con un disco simulado: UDMA 2 y bandeja abierta
   no tocan nada; modo recortado al del disco; disco que dice que no;
   disco siempre ocupado (sale a los ~4 s sin tocar nada); lectura de la
   clave (2 a 5, otros valores no valen).
 * NKPConfig 2.21 o superior tiene la opcion UDMA.
 * Titulo del XBE NKP-V12_U26.

--------------------
Version 1.2 U25

 * ARREGLO v1.6: algunos juegos en 480p (Serious Sam, Fable, Panzer Dragoon
   Orta y los de la lista de los "480p Game Loaders" de Rocky5) salian con
   la imagen revuelta ("scrambled") lanzados desde un dash, y bien tras un
   IGR al juego. Con video_log.txt (U24D a U24D3) se vio que el juego pide
   lo mismo las dos veces: la unica diferencia es que desde el dash el
   kernel cambia el modo entero y tras el IGR toma el atajo de "mismo modo".
 * NUEVO: REPEATMODE en nkpatcher.ini (y REPEAT_MODE en config.inc), 1 por
   defecto: cada AvSetDisplayMode se hace dos veces seguidas con lo mismo; la
   segunda es "mismo modo", como tras el IGR. 0 = una vez (como antes).
   Probado en una v1.6 con Serious Sam, Fable y Panzer Dragoon Orta (bien a
   la primera, con 480p y con 720p marcados), un juego en 720p y Kung Fu
   Chaos (sin cambios). Ya no hacen falta los loaders de Rocky5.
 * QUITADA la clave FULLMODE de la U24 (no arreglaba nada). GPF_FULLMODE
   sigue en la tabla de juegos.
 * NKPConfig 2.20 o superior tiene la opcion REPEATMODE.
 * Titulo del XBE NKP-V12_U25.

--------------------
Version 1.2 U24 (prueba)

 * NUEVO (prueba): clave FULLMODE en nkpatcher.ini (se pone a mano, NKPConfig
   aun no la tiene). FULLMODE = 1 da GPF_FULLMODE a todos los juegos: cada
   vez que un juego cambia de modo de video, el kernel programa el chip de
   video entero en vez de tomar el atajo "ya estoy en este modo". Sirve para
   probar los juegos que se ven mal en una v1.6 sin el "480p Game Loader"
   (CDX / EvoX / PD1) de Rocky5. FULLMODE = 0 (o sin la clave) = como antes,
   solo los juegos de la tabla de gamepatch.asm.
   Los juegos que vayan bien se pasaran a la tabla por Title ID.
 * Kung Fu Chaos sigue con GPF_NOFORCE (FULLMODE solo anade el modo
   completo, no quita nada de la tabla).
 * Comprobado en emulador: lectura de la clave (0, 1, valor malo, al final de
   un ini largo) y la marca en el gancho de los juegos.
 * make_nkp12.bat y make_nkp12_with_listing.bat generan evoxdash.xbe (antes
   default.xbe).
 * Titulo del XBE NKP-V12_U24.

--------------------
Version 1.2 U23

 * ARREGLO CCI: las lecturas de un disco CCI las hace ahora un hilo propio
   (cci_thread, prioridad 16, por encima de los hilos del juego), como un
   lector de DVD: la peticion solo se pone en cola y se devuelve "pendiente"
   al momento, sin esperar nada. Antes se leia y descomprimia en el momento,
   esperando al bloqueo y al disco duro, y eso no se puede hacer si la
   peticion llega a IRQL 2 (DPC), como hace el streaming de musica de
   Frogger - Ancient Shadow: se congelaba en "Press Start". Con ISO no
   pasaba porque la peticion se pasa al disco duro sin esperar.
   El registro de depuracion (U23D) mostraba la ultima lectura (cabecera de
   sound\st_title.rws) terminada bien y despues ya nada.
 * El hilo se crea al montar el primer CCI (cci_start_thread). Si no se
   pudiera crear, las lecturas siguen como antes (sincronas).
 * Comprobado en emulador: las pruebas de siempre (CCI de 1 y 2 trozos, ISO,
   mezcla, cabecera rota, datos corruptos) y con el CCI de Frogger: 280
   lecturas comparadas con el descompresor de referencia, cola de varias
   lecturas completadas en orden, ninguna espera dentro de la peticion.
 * Las ISO no cambian.
 * Titulo del XBE NKP-V12_U23.

--------------------
Version 1.2 U22

 * ARREGLO: nkpatcher.ini se leia solo hasta 2048 bytes (CFG_BUF_SIZE). El
   fichero que escribe NKPConfig (hasta la 2.16) ocupa unos 3,2 KB, asi que
   DASH, DUALBOOT, LED_DUALBOOT, DASH_DUALBOOT e IGR_* se ignoraban y
   arrancaba el dash de config.inc. Ahora se leen hasta 8192 bytes.
   Comprobado en emulador con el nkpatcher.ini real (DASH = XBMC4Gamers), con
   el de NKPConfig 2.17 y con uno de casi 8 KB con DASH al final.
   NKPConfig 2.17 ademas pone todos los ajustes al principio del fichero.
 * Titulo del XBE NKP-V12_U22.

--------------------
Version 1.2 U21

 * nkpatcher.ini ya no va en el pack: se genera con NKPConfig (2.0 o
   posterior), que lo escribe completo y comentado en E:\NKP12\ al
   guardar. Sin ese fichero NKPatcher arranca con lo de config.inc.
 * Un solo ernie.asm (se compila con make_ernie.bat o
   make_ernie_with_listing.bat). Quitados ernie_2026.asm,
   make_ernie_2026_with_listing.bat y el ernie.xtf compilado.
     Reloj: fecha minima 16/12/2026, maxima 31/12/2099.
     Lista (se lanza el primero que exista; si no hay ninguno, el
     primero igualmente):
       C:\bioses\default.xbe
       C:\default.xbe
       E:\bios\default.xbe
 * config.inc: DB_PATH3 y OPEN_PATH3 = F:\dashboard\default.xbe,
   RESCUE_DASH3 = E:\rescuedash\default.xbe.
 * Quitados del pack la carpeta .git y list_nkp12.txt (se genera al
   compilar con listado).
 * Titulo del XBE NKP-V12_U21.

--------------------
Version 1.2 U20

 * NUEVO: opcion BIOSCHECK en nkpatcher.ini (y BIOS_CHECK en config.inc,
   valor por defecto 1).
     1 = comprobar que la BIOS es original de Microsoft (como hasta ahora):
         con una BIOS hackeada no se parchea nada y solo se lanza el dash.
     0 = no comprobarla: la BIOS se da por original y se parchea siempre.
         OJO: con una BIOS hackeada la consola no arrancara; se vuelve a
         poner 1 por FTP o desde un dash de rescate.
   Se lee antes de la comprobacion (nkpatcher.ini se lee siempre antes).
   Si falta la linea o el valor no es 0 / 1, vale BIOS_CHECK.
   Comprobado en emulador: sin fichero, 0, 1, 2 (no valido) y el
   nkpatcher.ini de ejemplo.
 * nkpatcher.ini: en VIDEO y FLICKER, "do not touch it" pasa a "default"
   (igual que en NKPConfig).
 * Quitados del pack fan.bin, led.bin y video.bin: desde la U01 no se usan
   (todo va en nkpatcher.ini).
 * Titulo del XBE NKP-V12_U20.

--------------------
Version 1.2 U19

 * CORREGIDO: con VIDEO = 1 (480p) la consola entraba en un bucle de
   reinicios. Desde la U09 los parches de juegos cambian las entradas de
   AvSetDisplayMode y AvSendTVEncoderOption en la tabla de exports, y se
   instalaban antes que el forzado de 480p. installvideoprogr busca
   AvSetDisplayMode por esa entrada, asi que parcheaba el codigo de
   NKPatcher (patchav) en vez del kernel. Solo se notaba con GAME_PATCHES
   activado (U17 y U18) y VIDEO = 1 o 2.
 * Los parches de juegos (macro gamepatches) se instalan ahora al final,
   despues de videorgb, videoprogr y flickerfilter, en los 7 kernels. La
   direccion de gp_noforce se escribe en la copia ya hecha de
   patchvideoprogr.
 * Comprobado en emulador con el kernel 5101 volcado: NKPatcher entero
   parchea el kernel y despues una llamada de un juego a AvSetDisplayMode
   con 0801010D llega al kernel como 88070701 (480p), o como 0801010D si el
   juego es Kung Fu Chaos. Con la U18 la misma prueba se cuelga.
 * Titulo del XBE NKP-V12_U19.

Version 1.2 U18

 * Creditos completos (seccion CREDITS arriba, en
   CAMBIOS_1.1U04_a_1.2.txt, en las cabeceras y en el texto del XBE).
 * Titulo del XBE NKP-V12_U18.

Version 1.2 U17

 * nkpatcher.ini mas simple, solo numeros:
     FAN      = 0 (= 20 %) o de 20 a 100; del 1 al 19 no vale
     VIDEO    = 0 sin parches, 1 480p, 2 VGA
     FLICKER  = 0 sin parche, 1 a 5 valor del filtro
     SHADOWC  = 1 activado, 0 desactivado
     DUALBOOT = 1 activado, 0 desactivado
     HDD      = 1 F ocupa el resto del disco, 2 F hasta 137 GB + G
                (sustituye a PARTITION_METHOD de config.inc; si el disco
                tiene su propia tabla de particiones, manda la del disco)
   Las palabras de antes (DEFAULT, 480P, VGA, ON, OFF) ya no valen en estas
   claves; un valor no valido deja lo de config.inc. LED, dashes e IGR no
   cambian.
 * Kung Fu Chaos vuelve a la tabla de juegos con GPF_NOFORCE (GAME_PATCHES
   activado): con VIDEO = 1 todo se fuerza a 480p menos este juego, que
   sale en 480i (forzado a 480p se ve con fantasmas, como con cualquier
   BIOS salvo el "Force 480p" de Cerbios).
 * Titulo del XBE NKP-V12_U17.

Version 1.2 U16

 * Kung Fu Chaos: CAUSA REAL ENCONTRADA. En la U01, al quitar la lectura
   de flicker.bin, se quedaron en nkp_top.asm (despues de bios_check) las
   ultimas lineas de aquella lectura. Se ejecutaban siempre y activaban el
   filtro de parpadeo en todos los juegos, dijera lo que dijera
   nkpatcher.ini. Kung Fu Chaos, que dibuja por campos, se veia corrupto
   con el filtro. Las pruebas U13T2/U13T3 quitaban tambien el filtro (por
   eso se veian bien); el IGR no tenia nada que ver.
 * Quitadas esas lineas: el filtro de parpadeo solo lo pone FLICKER en
   nkpatcher.ini (DEFAULT = no se toca).
 * IGR: vuelve al metodo de siempre (entrada de la tabla de exports), con
   ECX y EDX guardados como en la U14. Se quita el enganche de la U15.
 * Titulo del XBE NKP-V12_U16.

Version 1.2 U15

 * Kung Fu Chaos (pruebas U14 y U14A): no era EDX. Basta con desviar el
   export KeRaiseIrqlToDpcLevel (aunque el desvio no haga nada) para que
   se vea mal. Cerbios lleva exactamente el mismo codigo de IGR, pero
   dentro de la propia funcion del kernel; M8+ pone un jmp al principio de
   la funcion. NKPatcher cambiaba la entrada de la tabla de exports.
 * IGR: ahora se engancha como M8+: un jmp al principio de
   KeRaiseIrqlToDpcLevel hacia el codigo del IGR, que al terminar ejecuta
   los 15 bytes originales de la funcion (xor eax,eax / mov al,[irql] /
   mov byte [irql],2 / ret), copiados al instalar. La tabla de exports no
   se toca. Si en algun kernel la funcion no tiene esa forma, se usa el
   metodo de antes.
 * Titulo del XBE NKP-V12_U15.

Version 1.2 U14

 * Kung Fu Chaos: CAUSA ENCONTRADA (pruebas U13T, U13T2, U13T3). Era el
   IGR. Para vigilar el mando, NKPatcher desvia el export
   KeRaiseIrqlToDpcLevel; el kernel original solo cambia EAX, pero el
   desvio cambiaba EDX en cada llamada (y ECX cuando reconocia la llamada
   de XInputGetState). Kung Fu Chaos cuenta con que EDX no cambie y al
   empezar a jugar la imagen salia corrupta, con todos los NKPatcher
   (tambien la 1.1 U04). El nkpatcher6 antiguo (sin IGR) y las BIOS 4981,
   M8+ y Cerbios no lo tienen.
 * IGR: el desvio guarda y restaura ECX y EDX; solo cambia EAX, como el
   kernel. La pila queda exactamente igual que antes (comprobado en
   emulador con la version anterior).
 * Macrovision: se queda como en la U13 (solo la opcion 1, como M8+ y
   Cerbios).
 * GAME_PATCHES y GAME_DEBUG desactivados en config.inc (la tabla de juegos
   esta vacia). El codigo se queda por si hace falta para otro juego.
 * Titulo del XBE NKP-V12_U14.

Version 1.2 U13 (prueba, con GAME_DEBUG)

 * Kung Fu Chaos: encontrada la causa real. El parche de Macrovision de
   NKPatcher (de siempre, tambien en la 1.1 U04) mandaba a la salida de
   AvSendTVEncoderOption dos opciones: la 1 (MACROVISION_MODE) y la 10
   (MACROVISION_COMMIT). La 10 no solo aplica Macrovision: programa el
   chip de video y el NV2A para el modo actual. Kung Fu Chaos la usa al
   empezar a jugar (dibujo por campos) y sin ella la imagen sale corrupta.
   Las BIOS M8+ (kernel 5838) y Cerbios 2.4.2 solo anulan la opcion 1.
 * Parche de Macrovision: ahora solo anula la opcion 1 (igual que M8+ y
   Cerbios). Macrovision sigue desactivado.
 * Quitada la entrada de Kung Fu Chaos de la tabla de juegos (GPF_FULLMODE
   y GPF_FIELD ya no hacen falta; el codigo se queda por si otro juego los
   necesita).
 * Titulo del XBE NKP-V12_U13.

Version 1.2 U12 (prueba, con GAME_DEBUG)

 * IGR nuevo, como en Cerbios: tres combinaciones configurables en
   nkpatcher.ini, una cifra hexadecimal por boton (A 0, B 1, X 2, Y 3,
   NEGRO 4, BLANCO 5, GATILLO IZQ 6, GATILLO DER 7, ARRIBA 8, ABAJO 9,
   IZQUIERDA A, DERECHA B, START C, BACK D, STICK IZQ E, STICK DER F;
   OFF = no usar):
     IGR_DASH = 67CD  gatillos + Start + Back    -> reinicio rapido al dash
     IGR_GAME = 467C  negro + gatillos + Start   -> reinicio rapido al juego
                                                    que se esta ejecutando
     IGR_FULL = 467D  negro + gatillos + Back    -> reinicio completo
   Valores por defecto en config.inc (IGR_MASK_DASH/GAME/FULL). Botones
   analogicos pulsados a partir de 40h. IGR_GAME relanza el XBE en marcha
   (XeImageFileName del kernel); si no hay ruta, va al dash.
 * Quitados IGR_TO_DASHBOARD e IGR_FULL_REBOOT de config.inc (ahora es
   IGR_DASH / IGR_FULL). El codigo del IGR pasa de sign_space a expd_space
   (ya no cabia).
 * Titulo del XBE NKP-V12_U12.

Version 1.2 U11 (prueba, con GAME_DEBUG)

 * La U10 tampoco bastaba (la opcion 15 se contesta igual que Cerbios).
   Ejecutando en un emulador el AvSetDisplayMode del kernel 5101 y la
   rutina Conexant de Cerbios 2.4.2 con los mismos modos y comparando lo
   que escriben en el hardware: en los modos de definicion estandar
   (0801010D, 08010119, 04010101) solo cambian 2 de 273 escrituras, los
   registros del NV2A 680680h y 680684h (5101: 610h y 1; Cerbios: C6ED0h y
   20Dh = 525 lineas). En 480p y 720p no hay ninguna diferencia.
 * GPF_FIELD: patchav ahora llama al AvSetDisplayMode real y, si el modo
   que queda puesto es de definicion estandar y el chip es un Conexant
   (responde en SMBus 8Ah), escribe en esos dos registros los valores de
   Cerbios. Solo Conexant (v1.0 a v1.3) por ahora.
 * GAME_DEBUG: el log anota cada vez que se escriben.
 * Titulo del XBE NKP-V12_U11.

Version 1.2 U10 (prueba, con GAME_DEBUG)

 * La U09 no bastaba. Otra diferencia con Cerbios 2.4.2: un juego que
   dibuja por campos pregunta a AvSendTVEncoderOption (opcion 15) que
   campo se esta mostrando (par o impar). El kernel original lo lee del
   puerto 80C0h (bit 5) con cualquier chip; Cerbios se lo pregunta al chip:
   Conexant (SMBus 8Ah) registro 6, bit 0; Xcalibur (E0h) contesta 2 (no
   se sabe); Focus no contesta. Con el campo equivocado el juego dibuja en
   la mitad que no toca: imagen doble y a rayas.
 * NUEVO flag GPF_FIELD en gamepatch.asm (idea de Cerbios 2.4.2): el export
   AvSendTVEncoderOption pasa primero por NKPatcher (patchopt). Con la
   opcion 15 y un juego con ese flag contesta como Cerbios; el chip se
   detecta preguntandole por SMBus (HalReadSMBusValue). Otras opciones u
   otros juegos: el kernel de siempre.
 * Kung Fu Chaos: GPF_FULLMODE + GPF_FIELD.
 * GAME_DEBUG: el log anota las 8 primeras respuestas a la opcion 15.
 * Titulo del XBE NKP-V12_U10.

Version 1.2 U09 (prueba, con GAME_DEBUG)

 * Kung Fu Chaos: encontrada la causa comparando el kernel 5101 con el de
   Cerbios 2.4.2. Cuando a AvSetDisplayMode se le pide el modo que ya esta
   puesto, el kernel toma un atajo: solo cambia pitch, formato y
   framebuffer y no vuelve a programar el chip de video. Kung Fu Chaos pide
   dos veces el mismo modo (la segunda con el pitch a la mitad, dibujo por
   campos) y con el atajo la imagen sale corrupta (NTSC, PAL, con 480p o
   sin el). Cerbios 2.4.2 no usa el atajo en la tercera llamada a
   AvSetDisplayMode.
 * NUEVO flag GPF_FULLMODE en gamepatch.asm (idea de Cerbios 2.4.2): el
   export AvSetDisplayMode pasa primero por NKPatcher (patchav) y, mientras
   se ejecuta un juego con ese flag, borra el "modo actual" del kernel para
   que el modo se programe siempre entero. La variable se busca en
   AvSetDisplayMode por los bytes C1 E8 03 39 1D (8003B4ACh en el 5101); si
   no se encuentra, el flag no hace nada.
 * Kung Fu Chaos lleva ahora solo GPF_FULLMODE (sin GPF_NOFORCE): ve la
   marca 480p real y, con VIDEO = 480P, se fuerza a 480p como los demas.
 * KERNEL_DUMP desactivado; GAME_DEBUG sigue activado (log: "modo
   completo" cada vez que se borra el modo; LED rojo).
 * Titulo del XBE NKP-V12_U09.

Version 1.2 U08 (version de diagnostico)

 * NUEVO: KERNEL_DUMP en config.inc (activado en esta version, solo para
   pruebas). Al arrancar, antes de parchear nada, escribe el kernel que hay
   en memoria en E:\NKP12\kernel_NNNN.bin (NNNN = version del kernel). Las
   paginas que no estan en memoria (INIT) van como ceros. Solo una vez: si
   el fichero ya existe no se escribe. Sirve para comparar las rutinas de
   video del kernel con las de Cerbios (Kung Fu Chaos).
 * GAME_DEBUG sigue activado.
 * Titulo del XBE NKP-V12_U08.

Version 1.2 U07 (version de diagnostico)

 * NUEVO: GAME_DEBUG en config.inc (activado en esta version, solo para
   pruebas, necesita GAME_PATCHES). Escribe en E:\NKP12\video_log.txt
   (GAME_LOG_FILE) cada XBE que arranca (Title ID), cada lectura del
   ajuste de video XC_VIDEO (valor leido y devuelto) y cada llamada de un
   juego a AvSetDisplayMode (Step, Mode, Format, Pitch, FrameBuffer).
   Maximo 400 lineas por arranque; [n] al principio = IRQL.
   LED: NARANJA = ha arrancado un juego de la tabla que no se fuerza;
   ROJO = a ese juego se le ha escondido la marca 480p.
 * ernie_2026.asm y make_ernie_2026_with_listing.bat anadidos al pack
   (junto al ernie.asm de siempre; los dos generan ernie.xtf).
 * Titulo del XBE NKP-V12_U07.

Version 1.2 U06

 * Kung Fu Chaos se ve mal (y en 480i) en v1.3 y v1.6 siempre que el 480p
   este marcado en el dashboard de MS, forzado o no; sin la marca se ve
   bien en 480i. Ahora NKPatcher le esconde la marca: el export
   ExQueryNonVolatileSetting pasa primero por NKPatcher (patchnvs) y, con
   un juego GPF_NOFORCE cargado, quita el bit 480p (00080000h) del valor
   XC_VIDEO (indice 8) que recibe el juego. La EEPROM no se toca y el dash
   y los demas juegos ven el valor real.
 * Los parches de juegos se instalan con cualquier VIDEO (tambien DEFAULT),
   siempre que GAME_PATCHES este activado en config.inc.
 * Titulo del XBE NKP-V12_U06.

Version 1.2 U05

 * Kung Fu Chaos: el parche del byte 0xC652D (quitar el flag de
   entrelazado) solo funciona con Cerbios debajo; con cualquier otra BIOS
   el juego se ve con fantasmas en 480p, forzado o no (v1.3 y v1.6). Es un
   problema conocido del juego: dibuja por campos de 240 lineas y solo los
   modos "Force 480p" de Cerbios o un XboxHD+ lo muestran bien en 480p.
   Ahora Kung Fu Chaos solo lleva GPF_NOFORCE, sin bytes: con VIDEO = 480P
   todo se fuerza menos este juego, que sale en 480i como el original.
   En una v1.6 sigue haciendo falta no marcar el 480p en el dashboard de MS
   (fallo del Xcalibur, igual que sin NKPatcher).
 * gamepatch.asm: una entrada puede tener longitud 0 (solo flags).
 * Titulo del XBE NKP-V12_U05.

Version 1.2 U04

 * Kung Fu Chaos seguia viendose doble con el 480p forzado, aun con el
   parche (tambien con el default.xbe parcheado en el disco): el forzado
   convierte tambien su modo de 240 lineas. Ahora cada juego de la tabla de
   gamepatch.asm puede llevar el flag GPF_NOFORCE: mientras ese juego se
   ejecuta NKPatcher no fuerza el progresivo y el juego elige el modo solo.
   Kung Fu Chaos lo lleva: sale en 480p si el 480p esta activado en el
   dashboard de Microsoft (como en la prueba buena con el XBE parcheado).
   Con cualquier otro XBE el forzado vuelve a funcionar.
   (patchgame anota en gp_noforce si el XBE cargado es uno de esos juegos y
   patchvideoprogr lo comprueba antes de cambiar el modo.)
 * Titulo del XBE NKP-V12_U04.

Version 1.2 U03

 * config.cfg pasa a llamarse E:\NKP12\nkpatcher.ini (CFG_FILE).
 * FAN: quitado AUTO; FAN = DEFAULT = 20 % (o de 20 a 100). El IGR vuelve a
   ser el original (siempre velocidad fija).
 * NUEVO: GAME_PATCHES en config.inc (activado) y gamepatch.asm: parches en
   memoria para algunos juegos, solo cuando NKPatcher fuerza el progresivo
   (VIDEO = 480P o VGA, cable HDTV). NtAllocateVirtualMemory pasa primero por
   NKPatcher, que mira el Title ID del XBE cargado y, si estan los bytes
   originales, los cambia (los ficheros del disco no se tocan).
   - Kung Fu Chaos (NTSC, 4D530031): 0xC652D, quita el flag
     D3DPRESENTFLAG_INTERLACED (20h) de su configuracion de video. Antes, con
     480p forzado, se veia doble y a rayas; ahora sale en 480p de verdad.
 * CORREGIDO: BOOTDASH_SIZE era 80 y las rutas de DASH / DASH_DUALBOOT
   pueden tener 127 caracteres (+ el 0): ahora 128.
 * Titulo del XBE NKP-V12_U03.

Version 1.2 U02

 * config.cfg: claves nuevas DUALBOOT = ON / OFF (sustituye a TRAY_BOOT) y
   LED_DUALBOOT = color del LED en modo dual boot (sustituye a
   ALTDASH_LED_COLOR; mismos nombres o hex que LED).
 * config.cfg: VIDEO solo con palabras: DEFAULT (no tocar), 480P (fuerza
   480p) y VGA (RGB + 480p). FLICKER = DEFAULT (no tocar) o 1 a 5.
 * config.cfg de ejemplo ordenado, con el dual boot agrupado al final.
 * Titulo del XBE NKP-V12_U02.

Version 1.2 U01

 * NUEVO: E:\NKP12\config.cfg (CFG_FILE), un fichero de texto que se lee al
   arrancar (antes de la comprobacion de BIOS). Fichero nuevo nkpcfg.asm y
   un config.cfg de ejemplo comentado. Claves:
     LED = GREEN...  o hex       FAN = 20-100 (%) o AUTO
     VIDEO = 0 nada, 1 componentes (480p), 2 VGA (RGB + 480p)  (U02: palabras)
     FLICKER = 0-5 (U02: DEFAULT o 1-5)  SHADOWC = ON / OFF
     DASH = primer dash con arranque normal (sustituye a DASHBOARD_PATH)
     DASH_DUALBOOT = primer dash con la bandeja abierta (sustituye a OPEN_PATH)
   Rutas con C: E: F: G: X: Y: Z: o \Device\...; se respetan mayusculas y
   minusculas. Lo que no este o no sea valido se toma de config.inc. DASH y
   DASH_DUALBOOT tambien se usan con BIOS no original. Admite UTF-8 con BOM.
 * ELIMINADOS fan.bin, led.bin, video.bin, flicker.bin y shadowc.bin (y
   FAN_FILE, LED_FILE, VIDEO_FILE, FLICKER_FILE y SHADOWC_OFF_FILE).
 * FAN: el 20 % (valor 10) ya es valido. FAN = AUTO / FAN_SPEED 0: no se toca
   el ventilador, y el IGR tambien lo deja en automatico.
 * Rutas de los dashes DB1 / DB4 hasta 127 caracteres.
 * Titulo del XBE NKP-V12_U01.

Version 1.2 U00

 * NUEVO: soporte CCI (ISO comprimida de Repackinator/Cerbios) en la unidad
   de DVD virtual (CdRom1). Opcion CCI_SUPPORT en config.inc (activada);
   comentada, el DVD virtual solo monta ISO como el NKPatcher original.
   Ficheros nuevos: ccidrv.asm (montaje y lectura CCI) y lz4dec.asm.
   - Si el fichero que manda el loader empieza por 'CCIM' es CCI: se lee
     el indice y cada sector se descomprime (LZ4) al leerlo. Si no, ISO.
   - Juegos partidos (nombre.1.cci, nombre.2.cci): cada trozo es un CCI
     completo y funcionan. No se pueden mezclar trozos ISO y CCI.
   - Los .cci se leen con un segundo handle sincrono y sin cache.
   - Las paginas de la cache del kernel son de solo lectura para la CPU
     (el disco las llena por DMA): cada sector CCI se escribe con CR0.WP
     desactivado y las interrupciones cortadas durante esa escritura.
   - Memoria: unos 38 KB de pool mientras hay un CCI montado.
   - Probado: Smashing Drive (USA).cci arranca (v1.6, BIOS original).
 * NUEVO: el loader de los juegos CCI (default.xbe de Repackinator, Hermes
   attach.xbe, version antigua y nueva con .cso) descarta los .cci si no
   hay Cerbios. parchear_loader_cci.bat
   (aparte) lo parchea en el PC o en la Xbox por FTP (E:, F:, G:\Games),
   renombrando el original a default.xbe.cerbios.
 * NUEVO: CCI_DEBUG_LOG en config.inc (solo pruebas, comentado): el DVD
   virtual escribe en E:\NKP12\cci_log.txt lo que hace (montaje, cabecera
   CCI, IOCTLs, lecturas, pasos de las 8 primeras lecturas CCI y errores),
   como mucho 400 lineas por arranque.
 * CAMBIADO: la carpeta de ficheros de NKPatcher pasa a ser E:\NKP12\
   (NKP12_DIR en config.inc): fan.bin, led.bin, video.bin, flicker.bin,
   shadowc.bin y cci_log.txt (desde la U01: config.cfg y cci_log.txt).
 * CORREGIDO: al montar una imagen (IOCTL 1EE7CD01) se comprobaba el valor
   devuelto por IoDeleteDevice, que no devuelve nada: con basura negativa en
   EAX el montaje se cortaba antes de enlazar el DVD virtual.
 * CAMBIADO: titulo del XBE NKP-V12_U00, make_nkp12.bat.

--------------------
Version recortada U05 (historial)
--------------------
 * ELIMINADO el config de runtime: ya no existen config_runtime.inc, rtc.asm,
   make_runtime.bat ni NKP11_config.bin, y NKPatcher ya no lee
   E:\NKP11\NKP11_config.bin ni NKP11_config_open.bin.
   Todas las opciones se fijan al compilar en config.inc.
   (FAN.bin, LED.bin y VIDEO.bin se siguen leyendo si existen)
 * ELIMINADO PATCH_BACK_MS_KEY (y PB_OPEN_PATH / PATCHBACK_LED_COLOR).
 * ELIMINADO TRI_BOOT (y TRIBOOT_LED_COLOR). El dual boot (TRAY_BOOT) se mantiene.
 * ELIMINADO el King boot (KINGROACH_VERSION, NDURE 3.X) y la comprobacion
   de E:\NKP11\boot1.bin. Con la bandeja abierta solo queda el dual boot.
 * ELIMINADOS OPEN_DASH_WITH_NKP y OPEN_DASH_shadowC_OFF: con la bandeja
   abierta OPEN_PATH arranca siempre con todas las funciones de NKPatcher.
   (E:\NKP11\shadowC_off.bin sigue funcionando como interruptor de emergencia)
 * MOVIDAS a config.inc las rutas de shadowC_off.bin, FAN.bin,
   LED.bin, VIDEO.bin y los dashes de rescate.
 * ANADIDO un tercer dash de rescate (RESCUE_DASH3).
 * ANADIDOS OPEN_PATH2 y OPEN_PATH3 (dashes alternativos para la bandeja abierta).
 * ELIMINADA la comprobacion del reloj (LED en ciclo y E:\NKP11\clock.xbe).
 * ANADIDO CLOCK_MIN (se activa/desactiva en config.inc): si el reloj es
   anterior a CLOCK_MIN_YEAR/MONTH/DAY se pone en esa fecha.
 * ernie.asm: fecha minima del reloj 15/12/2026 y maxima 31/12/2099
   (ernie.xtf recompilado).
 * DRIVE_C_REAL admite ACTUAL_C_DRIVE de 1 a 19 (una o dos cifras).
 * ANADIDO DEBUG_LED (solo para pruebas): el LED indica hasta donde llega.
 * CORREGIDO: los push de .devn/.devn2/.dosn (cdromimagedrv.asm) y el sub de
   .frame (nkpatcher.asm) se escriben en bytes, para que tengan siempre el
   tamano que esperan los parches, compile la version de NASM que compile.
 * ANADIDO RESCUE_LED_COLOR en config.inc (antes 00A5h fijo en nkpatcher.asm):
   color del LED cuando no encuentra un dash y prueba los siguientes/rescate.
 * ANADIDO E:\NKP11\flicker.bin (FLICKER_FILE): 1 byte, 0 = filtro de parpadeo
   desactivado, 1 a 5 = activado con ese valor. Manda sobre config.inc y
   sobre el bit del filtro de video.bin. Si no existe, no cambia nada.
 * ANADIDA comprobacion de BIOS original: al arrancar se lee la flash como
   el backup de EvoX (MmMapIoSpace FFC00000h, 1 MB, rep movsd) y se calcula
   el CRC32 del 1 MB. Si no es una de las 9 BIOS originales de Microsoft no
   se parchea nada (ni ventilador, ni video, ni LED): solo se lanzan los
   dashes, respetando el dual boot.
 * U05C: ANADIDO soporte CCI (ISO comprimida de Repackinator/Cerbios) en la
   unidad de DVD virtual (CdRom1), ficheros nuevos ccidrv.asm y lz4dec.asm.
   Si el fichero que manda el loader empieza por 'CCIM' se descomprime al
   leer (LZ4, sector a sector); si no, se lee como ISO igual que siempre.
   Los juegos partidos (nombre.1.cci, nombre.2.cci) funcionan. No se pueden
   mezclar trozos ISO y CCI. Pensado para el loader attach.xbe de Repackinator
   (Hermes) parcheado (ver 1.2 U00).
 * U05C: pruebas del soporte CCI (CCI_DEBUG_LOG, CCI_CACHED_READ y el arreglo
   de la escritura en la cache): pasaron a la version 1.2 U00.
 * ELIMINADO XBL_BLOCK (bloqueo de Xbox Live).
 * ELIMINADA la EEPROM virtual (virteeprom.asm, VIRTUAL_EEPROM_PATH y
   la comprobacion de E:\NKP11\EEPROM_off.bin).

Nkpatcher 11 (Unofficial) 
with-vga6 patches

--------------------
Installation
--------------------

 * Just put all the files in any directory of your choice
   edit the config.inc and config_runtime.inc to your liking and run the make file's
   the output will be evoxdash.xbe (habibi signed)
    Note;
	There is a config_runtime.inc,
	 that is the file you edit to get a runtime config file for NKP11.
	 then you run the make_runtime.bat to get the NKP11_config.bin that you FTP to E:\NKP11\
	 now if that file is there NKPatcher will use it's options .

----------------
Software License
----------------

This software is released under GNU General Public License version 2. See
the file COPYING for details.
 -rmenhal  < orignal author and creator of this Excellent Kernal patcher

Notes
-----

 * Nkpatcher now has IGR and automatic game region setting. Remember to
   disable these features from your (Evox) dashboard so that they won't
   interfere.

Files
-----

 * config.inc: kernel patcher configuration (all user setting are there)

 * config_runtime.inc: runtime patcher configuration (some user setting are there)

 * xboxapp.asm: source code for the Xbox application (nkpatcher.xbe).
                contains also some configuration options at the beginning of
                the file.

 * nkpatcher.asm: source code for the core kernel patcher

 * diskimagedrv.asm: source code for virtual/shadow C drive

 * cdromimagedrv.asm: source code for virtual CD/DVD device driver

 * xa_lba48.asm: LBA48 and partition table, gather feature parameters.

 * lba48.asm: LBA48 kernel patch

 * virteeprom.asm: virtual EEPROM kernel patch

 * NKP_top.asm: code added by xman954

 * rtc.asm: runtime config asm


-------
--------------------
changes
--------------------
From version version 11-U03 to version 11-U04 (Unofficial)

 * UPDATED to Dr oldschool's VGA 10 patches

 * ADDED 3 different config files E:\NKP11\ video.bin, led.bin, fan.bin that are read (if used)
	after the runtime_config file (if used)
		
 * ADDED DUS's Flicker Filter patch

 * ADDED fan and led reset to IGR

 * UPDATED clock check time to 2007/3/3 use with updated ernie.xtf (included)

---------------------

From version version 11-U02 to version 11-U03 (Unofficial)

 * NOTE most options can be now turned on/off when using the runtime config file (NKP11_config_open.bin
    use the normal runtime config file and rename )

 * ADDED option for king boot mode NDURE 3.X

 * ADDED option for a second runtime config file, one that is used for tray open 

 * CHANGED option for boot only to dash so that it can be configured in the runtime config (if used)

 * ADDED VGA 7 patch (Dr oldschool)

 * FIXED LED mode for Green, it will now blink when open/close tray

 * CHANGED location of config files to E:\NKP11\ shadowC_off.bin, eeprom_off.bin, NKP11_config.bin
       NKP11_config_open.bin, and boot1.bin (using king boot mode) 

 * CHANGED clock check date to more current 7-7-2006 (use included ernie.xtf for NDURE only)
       it test the clock in tray open state now and if not set it will load E:\NKP11\clock.xbe (if found)
       or the normal dash and set the LED to G,O,R,off to let you know the clock need to be set
       and it's in a modded state (set clock, do IGR and/or reboot to use normaly)

 * REMOVED clock check from config file options
     if you want it, you must put a copy of the MS xboxdash.xbe or other
      in E:\NKP11\ as clock.xbe (E:\NKP11\clock.xbe) 

--------------------

From version version 11-U01 to version 11-U02 (Unofficial)

 * ADDED two global override functions
	now there is a easy way to disable the shadowC and virtual EEPROM for making system changes.
	just put any file named shadowC_off.bin and/or EEPROM_off.bin in the root of E:\
	reboot and do what you need then delete or rename it.

 * ADDED A FEW MORE LED COLOR OPTIONS

 * ADDED dash testing for habibi and patch back paths when using tray boot
	if not there it will default to tray open NKP options (no way to get error 21)	
	a invalid path will display a "fast" frag on the eject led

 * CHANGED the fan setting to only be used when NKPatching is done 
	that way nothing will be changed if using tri-boot,habibi or patch back for some XBL trick

 * ADDED a option for tri-boot led color for the same XBL reason
	also be sure to set the ALTDASH_LED_COLOR to GREEN if using habibi tray boot for XBL

 * FIXED the tray booting not being detected corrrectly after playing a orignal game (ROE)
	without any boot time increase 
	(see topic here http://forums.xbox-scene.com/index.php?showtopic=455188&view=findpost&p=3018013)

;----------------
From version 10-vga6-ts.01 to version 11-U01 (Unofficial)

 * ADDED a runtime config file E:\NKP11_config.bin
	that you can change some options at runtime

 * Added set the clock using the M$ dash (if it was set by the fonts)
 * Added path error indicators  (using eject led)

 * ADDED a 3 dash boot order
 	it test the path's in order
 	and if none found it will boot C:\rescuedash\default.xbe (on the real C)

 * Now has expanded tray booting options 
	1. boot habibi only (for testing other hacks)
	2. boot with a patched back M$ key
	3. boot a dash from any drive (habibi not needed and if not found 
	   it will start looking from the 3 boot order dashes)
	4. shadow C off (when tray booting)
	5. close tray after boot (for faster tray booting without tri-boot )

 * Added small code fragment to xboxapps.asm, diskimagedrv.asm and nkpatcher.asm
	 to enable these new features

;----------------
From version 10-vga6 to version 10-vga6-ts.01
 * Added small code fragment to xboxapps.asm to enable these new features
 * Added user settable fan speed
 * Added user settable led color for all boot options 
 * Added user configuration of tray state booting options (power or eject button)
    user now has options to set a alt_dash and led color for tray open boot 
    there is also a option to patch back the MS signature KEY to it's original	
    value and boot a MS signed xbe (for the NDURE exploit)
 * Added tri-boot a unique twist on dual-boot that will close the tray after 4 sec
    and check for a disk in the DVD drive and if there is a habibi signed disk
    it will boot it instead of the alt_dash (good for testing and recovery)
     note: it MUST be habibi signed or the xbox will error #21
           also in all tray open boots it will bypass NKpatcher completely, so all xbe's
           need to be habibi signed with xbedump (included in this package)
   Author: X-S member xman954

From version 10 to version 10-vga6:
 * Added force RGB video feature. This will patch kernel system call
   AvSetDisplayMode to configure GPU for RGsB signal if HDTV AV pack
   is detected. Intended for connecting the Xbox to VGA monitor.
   Connect AV pack Y output to monitor green input, Cr to monitor red
   input and Cb to monitor blue input. The monitor must support sync
   on green. If your monitor does not support sync on green, special
   sync separator circuit is required.

 * Added feature to convert 480i video modes to 480p. This will patch
   kernel system call AvSetDisplayMode to convert 480i video modes to
   480p if HDTV AV pack is detected. Enhances graphics quality for
   applications that run in 480i video mode only. Note that when using
   HDTV AV pack, progressive scan video output will be forced even if
   480p video support is disabled in msdash. 
   
   Author: Krists Krilovs <pow@pow.za.net>

From version 9 to version 10:
 * Added virtual EEPROM feature. This will patch kernel system calls
   HalReadSMBusValue and HalWriteSMBusValue such that EEPROM reads and writes
   are redirected to a user-specified file.

   It is possible to disable writing to the virtual EEPROM and it is also
   possible to continue using the real EEPROM but with writing disabled.
   Since the kernel keeps a cached copy of the EEPROM contents in RAM, you
   can modify EEPROM settings in software even when writing is disabled and
   the modifications will persist across quick reboots. The modifications
   are not actually written to the disk or actual EEPROM so they will
   disappear when you cold reboot. Therefore you can experiment with EEPROM
   settings and if you mess up, just do cold reboot. :)

   Note that some (homebrew) applications may access the EEPROM directly
   without going through the kernel, especially those based on Xbox-Linux
   project's code. The present feature does not protect against this.

   The virtual EEPROM feature is not enabled in the default compilation so go
   turn it on in config.inc and recompile.

From version 8.1 to version 9:
 * oz_paulb LBA48 and partition table support

 * Virtual C image may now be of any size. You can make a virtual drive from
   scratch by first creating a file (or copying any old), say 200 MB, and then
   formatting it. You can for example virtualize the F with the unformatted image
   first and then format F using Evox dashboard. Then copy stuff to F and then
   use the done image file to virtualize C. The number at the end of
   VIRTUAL_C_DRIVE option can be used to select any existing drive for
   virtualizing. I'm sure there are also Linux tools for creating a FATX file
   system inside a given file.

 * ACTUAL_C_DRIVE option makes the real C drive appear in the specified partition.
   You can now put a shadow image file into the real C drive. Use this option
   to make the real C drive appear for example as Partition7 or Partition8.
   Then make VIRTUAL_C_PATH point to blahblah\Partition8\blaablaa.img.

 * Moved the few configuration options in xboxapp.asm to config.inc. They're all
   in config.inc now.


From version 8 to version 8.1:
 * Fixed the version 8 problem (version 7 was fine) with kernels 5530 and above


From version 7 to version 8:
 * Added virtual/shadow C drive feature
 * Added virtual CD/DVD drive feature


 -rmenhal  
