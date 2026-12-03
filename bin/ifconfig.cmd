@rem ifconfig([-a] [-n] [iface [addr[/len]] [netmask mask] [up|down|dhcp]]): N in env:ERRORLEVEL
@rem   showOrConfigureNetworkInterface(arguments)
:ifconfig
@set ".ifc.all="&@set ".ifc.dry="
@goto .argp.parse

@rem arg: -a --all
:arg[-a][--all]
@set ".ifc.all=1"&@goto .argp.next

@rem arg: -n --dry-run
:arg[-n][--dry-run]
@set ".ifc.dry=1"&@goto .argp.next

@rem arg: -h --help
:arg[-h][--help][-?]
@echo usage: %~n0 [-a] [-n] [interface [address[/len]] [netmask mask] [up^|down^|dhcp]]
@echo   -a  also show disabled interfaces
@echo   -n  print the netsh commands instead of running them
@echo   dhcp is a banix extension: switch the interface to DHCP
@set ".ifc.all="&@set ".ifc.dry="&@set ".ifc.rc="&@goto .argp.stop

@rem main(): N in env:ERRORLEVEL
@rem   showOrChangeInterface()
:main
@set ".ifc.rc=0"&@call :.ifc.load
@call "%~dp0..\..\.balib\ifname\ifname.cmd" :.ifn.load
  @if "%argc%" == "0" (@call :.ifc.show.all&@goto main.end)
@set ".ifc.name=%argv[1]%"
@call :.ifc.unalias
  @if "%argc%" == "1" (@call :.ifc.show.one&@goto main.end)
@call :.ifc.change
  :main.end
@call "%~dp0..\..\.balib\ifname\ifname.cmd" :.ifn.clean&@call :.ifc.clean&@set "ERRORLEVEL=%.ifc.rc%"&@goto .std.err.out

@rem ifc.unalias(): S in env:.ifc.name
@rem   linuxNameToConnectionName(nameIn.ifc.name)
:.ifc.unalias
@call "%~dp0..\..\.balib\ifname\ifname.cmd" :.ifn.of.lx "%.ifc.name%"
  @if defined .ifn.r (@set ".ifc.name=%.ifn.r%"&@goto :eof)
  @if /i NOT "%.ifc.name%" == "lo" (@goto :eof)
@for /l %%I in (1,1,%.ifc.n%) do @call :.ifc.unalias.lo %%I
@goto :eof
  :.ifc.unalias.lo
@call set ".ifc.t=x%%.ifc.ip[%~1]%%"
  @if "%.ifc.t:~1,4%" == "127." (@call set ".ifc.name=%%.ifc.name[%~1]%%")
@goto :eof

@rem ifc.load(): void in env:.ifc.n .ifc.<field>[i]
@rem   readInterfacesFromNetsh()
:.ifc.load
@set ".ifc.n=0"&@set ".ifc.i="
@for /f "delims=" %%L in ('@call "%WinDir%\System32\netsh.exe" interface ip show config') do @set ".ifc.l=%%L"&@call :.ifc.load.line
@set ".ifc.dash="
@for /f "tokens=1-3*" %%A in ('@call "%WinDir%\System32\netsh.exe" interface show interface 2^>NUL') do @set ".ifc.l=%%D"&@set ".ifc.t=%%A"&@call :.ifc.load.state
@for %%G in (getmac.exe) do @if NOT "%%~$PATH:G" == "" @for /f "tokens=1,3 delims=," %%A in ('@call "%%~$PATH:G" /v /fo csv /nh 2^>NUL') do @set ".ifc.l=%%~A"&@set ".ifc.t=%%~B"&@call :.ifc.load.mac
@set ".ifc.l="&@set ".ifc.t="&@set ".ifc.v="&@set ".ifc.st="&@set ".ifc.pq="&@set ".ifc.fi="&@set ".ifc.dash="
@goto :eof
  :.ifc.load.line
@set ".ifc.l=%.ifc.l:"={q}%"
  @if NOT "%.ifc.l:~0,1%" == " " (@goto .ifc.load.head)
  @if NOT defined .ifc.i (@goto :eof)
@set ".ifc.v="
@for /f "tokens=1* delims=:" %%A in ("%.ifc.l%") do @for /f "tokens=*" %%V in ("%%B") do @set ".ifc.v=%%V"
  @if NOT defined .ifc.v (@goto :eof)
@set /a ".ifc.fi+=1"
  @if "%.ifc.fi%" == "1" (@set ".ifc.dhcp[%.ifc.i%]=%.ifc.v%"&@goto :eof)
@call :.ifc.kind
  @if "%.ifc.k%" == "prefix" (@goto .ifc.load.prefix)
  @if "%.ifc.k%" == "quad" (@set ".ifc.pq=%.ifc.v%"&@set ".ifc.st=quad"&@goto :eof)
  @if "%.ifc.k%" == "num" @if "%.ifc.st%" == "quad" (@set ".ifc.gw[%.ifc.i%]=%.ifc.pq%"&@set ".ifc.pq="&@set ".ifc.st=metric"&@goto :eof)
  @if "%.ifc.k%" == "num" (@set ".ifc.metric[%.ifc.i%]=%.ifc.v%")
@set ".ifc.st=metric"
@goto :eof
  :.ifc.load.prefix
@for /f "tokens=1-3" %%A in ("%.ifc.v%") do @set ".ifc.v=%%C"
@set ".ifc.v=%.ifc.v:)=%"
@call set ".ifc.t=%%.ifc.ip[%.ifc.i%]%%"
  @if NOT defined .ifc.t (@set ".ifc.ip[%.ifc.i%]=%.ifc.pq%"&@set ".ifc.mask[%.ifc.i%]=%.ifc.v%")
@set ".ifc.pq="&@set ".ifc.st=prefix"
@goto :eof
  :.ifc.load.head
@set ".ifc.t=%.ifc.l:*{q}=%"
  @if "%.ifc.t%" == "%.ifc.l%" (@set ".ifc.i="&@goto :eof)
@set /a ".ifc.n+=1"
@set ".ifc.i=%.ifc.n%"&@set ".ifc.fi=0"&@set ".ifc.st="&@set ".ifc.pq="
@set ".ifc.name[%.ifc.n%]=%.ifc.t:~0,-3%"
@set ".ifc.up[%.ifc.n%]=1"
@goto :eof
  :.ifc.load.state
  @if "%.ifc.t:~0,3%" == "---" (@set ".ifc.dash=1"&@goto :eof)
  @if NOT defined .ifc.dash (@goto :eof)
  @if NOT defined .ifc.l (@goto :eof)
@call :.ifc.find
  @if defined .ifc.f (@goto :eof)
@set /a ".ifc.n+=1"
@set ".ifc.name[%.ifc.n%]=%.ifc.l%"
@goto :eof
  :.ifc.load.mac
@call :.ifc.find
  @if NOT defined .ifc.f (@goto :eof)
@set ".ifc.t=%.ifc.t:-=:%"
@for %%C in (a b c d e f) do @call set ".ifc.t=%%.ifc.t:%%C=%%C%%"
@set ".ifc.mac[%.ifc.f%]=%.ifc.t%"
@goto :eof

@rem ifc.kind(): S in env:.ifc.k
@rem   classifyValueByShape(valueIn.ifc.v)
:.ifc.kind
@set ".ifc.k=text"
@set ".ifc.t=x%.ifc.v%"
@for %%D in (0 1 2 3 4 5 6 7 8 9) do @call set ".ifc.t=%%.ifc.t:%%D=%%"
  @if "%.ifc.t%" == "x" (@set ".ifc.k=num"&@goto :eof)
  @if "%.ifc.t%" == "x..." (@set ".ifc.k=quad"&@goto :eof)
@set ".ifc.t=%.ifc.v:/=%"
  @if "%.ifc.t%" == "%.ifc.v%" (@goto :eof)
@set ".ifc.t=%.ifc.v:(=%"
  @if NOT "%.ifc.t%" == "%.ifc.v%" (@set ".ifc.k=prefix")
@goto :eof

@rem ifc.find(): N in env:.ifc.f
@rem   findInterfaceIndexByName(nameIn.ifc.l)
:.ifc.find
@set ".ifc.f="
@for /l %%I in (1,1,%.ifc.n%) do @if NOT defined .ifc.f @call :.ifc.find.cmp %%I
@goto :eof
  :.ifc.find.cmp
@call set ".ifc.c=%%.ifc.name[%~1]%%"
  @if /i "%.ifc.c%" == "%.ifc.l%" (@set ".ifc.f=%~1")
@set ".ifc.c="
@goto :eof

@rem ifc.showAll(): void
@rem   printEveryInterface()
:.ifc.show.all
@for /l %%I in (1,1,%.ifc.n%) do @call :.ifc.show %%I
@goto :eof

@rem ifc.showOne(): N in env:.ifc.rc
@rem   printNamedInterface(nameIn.ifc.name)
:.ifc.show.one
@set ".ifc.l=%.ifc.name%"&@call :.ifc.find
  @if NOT defined .ifc.f (@set ".ifc.rc=1"&@echo(%~n0: "%.ifc.name%": error fetching interface information: Device not found>&2&@goto :eof)
@set ".ifc.all=1"&@call :.ifc.show %.ifc.f%
@goto :eof

@rem ifc.show(index): void
@rem   printInterfaceLikeNetTools(interfaceIndex)
:.ifc.show
@for %%F in (name up ip mask gw metric dhcp mac) do @call set ".ifc.s.%%F=%%.ifc.%%F[%~1]%%"
  @if NOT defined .ifc.s.up @if NOT defined .ifc.all (@goto .ifc.show.end)
@set ".ifc.s.flags=DOWN"
  @if defined .ifc.s.up (@set ".ifc.s.flags=UP")
  @if defined .ifc.s.ip (@set ".ifc.s.flags=%.ifc.s.flags%,RUNNING")
@set ".ifc.s.alt="
@call "%~dp0..\..\.balib\ifname\ifname.cmd" :.ifn.of.win "%.ifc.s.name%"
  @if defined .ifn.r (@set ".ifc.s.alt=%.ifc.s.name%"&@set ".ifc.s.name=%.ifn.r%")
@set ".ifc.t=x%.ifc.s.ip%"
  @if NOT defined .ifn.r @if "%.ifc.t:~1,4%" == "127." (@set ".ifc.s.alt=%.ifc.s.name%"&@set ".ifc.s.name=lo")
@set ".ifc.s.name=%.ifc.s.name:^=^^%"
@set ".ifc.s.name=%.ifc.s.name:&=^&%"
  @if defined .ifc.s.metric (@set ".ifc.s.metric=  metric %.ifc.s.metric%")
@echo(%.ifc.s.name%: flags=^<%.ifc.s.flags%^>%.ifc.s.metric%
  @if defined .ifc.s.ip (@call :.ifc.bcast)
  @if defined .ifc.s.ip (@echo(        inet %.ifc.s.ip%  netmask %.ifc.s.mask%  broadcast %.ifc.s.bc%)
  @if defined .ifc.s.gw (@echo(        gateway %.ifc.s.gw%)
  @if defined .ifc.s.dhcp (@echo(        dhcp %.ifc.s.dhcp%)
  @if defined .ifc.s.mac (@echo(        ether %.ifc.s.mac%)
  @if defined .ifc.s.alt (@call :.ifc.alt)
@echo(
  :.ifc.show.end
@for /f "delims==" %%V in ('@set .ifc.s. 2^>NUL') do @set "%%V="
@goto :eof

@rem ifc.alt(): void
@rem   printConnectionNameAsAltname(nameIn.ifc.s.alt)
:.ifc.alt
@set ".ifc.s.alt=%.ifc.s.alt:^=^^%"
@set ".ifc.s.alt=%.ifc.s.alt:&=^&%"
@echo(        altname %.ifc.s.alt%
@goto :eof

@rem ifc.bcast(): S in env:.ifc.s.bc
@rem   computeBroadcastAddress(addressIn.ifc.s.ip, maskIn.ifc.s.mask)
:.ifc.bcast
@set ".ifc.s.bc="
@for /f "tokens=1-4 delims=." %%A in ("%.ifc.s.ip%") do @for /f "tokens=1-4 delims=." %%E in ("%.ifc.s.mask%") do @call :.ifc.bcast.oct %%A %%E&@call :.ifc.bcast.oct %%B %%F&@call :.ifc.bcast.oct %%C %%G&@call :.ifc.bcast.oct %%D %%H
@set ".ifc.s.bc=%.ifc.s.bc:~1%"
@goto :eof
  :.ifc.bcast.oct
@set /a ".ifc.t=(%~1|(~%~2&255))&255"
@set ".ifc.s.bc=%.ifc.s.bc%.%.ifc.t%"
@goto :eof

@rem ifc.change(): N in env:.ifc.rc
@rem   applyAddressMaskAndStateChanges(argv[2..argc])
:.ifc.change
@set ".ifc.c.ip="&@set ".ifc.c.mask="&@set ".ifc.c.len="&@set ".ifc.c.state="&@set ".ifc.c.dhcp="&@set ".ifc.c.want="
@for /l %%J in (2,1,%argc%) do @call :.ifc.change.arg %%J
  @if defined .ifc.c.err (@goto .ifc.change.fail)
  @if defined .ifc.c.want (@set ".ifc.c.err=netmask needs a value"&@goto .ifc.change.fail)
@set ".ifc.l=%.ifc.name%"&@call :.ifc.find
  @if NOT defined .ifc.f (@set ".ifc.c.err=%.ifc.name%: Device not found"&@set ".ifc.rc=1"&@goto .ifc.change.fail)
  @if defined .ifc.c.len (@call :.ifc.len.mask)
  @if defined .ifc.c.err (@goto .ifc.change.fail)
  @if defined .ifc.c.dhcp (@call :.ifc.do.dhcp)
  @if defined .ifc.c.ip (@call :.ifc.do.addr) else @if defined .ifc.c.mask (@call :.ifc.do.addr)
  @if defined .ifc.c.state (@call :.ifc.do.state)
@goto .ifc.change.end
  :.ifc.change.fail
@call :.ifc.err
  :.ifc.change.end
@for /f "delims==" %%V in ('@set .ifc.c. 2^>NUL') do @set "%%V="
@goto :eof
  :.ifc.change.arg
@call set ".ifc.v=%%argv[%~1]%%"
  @if defined .ifc.c.want (@set ".ifc.c.want="&@set ".ifc.c.mask=%.ifc.v%"&@goto .ifc.change.quad)
  @if /i "%.ifc.v%" == "netmask" (@set ".ifc.c.want=1"&@goto :eof)
  @if /i "%.ifc.v%" == "up" (@set ".ifc.c.state=enabled"&@goto :eof)
  @if /i "%.ifc.v%" == "down" (@set ".ifc.c.state=disabled"&@goto :eof)
  @if /i "%.ifc.v%" == "dhcp" (@set ".ifc.c.dhcp=1"&@goto :eof)
@for /f "tokens=1,2 delims=/" %%A in ("%.ifc.v%") do @set ".ifc.c.ip=%%A"&@set ".ifc.c.len=%%B"
@set ".ifc.v=%.ifc.c.ip%"
  :.ifc.change.quad
@call :.ifc.kind
  @if NOT "%.ifc.k%" == "quad" (@set ".ifc.c.err=%.ifc.v%: unknown host or keyword"&@goto :eof)
@for /f "tokens=1-4 delims=." %%A in ("%.ifc.v%") do @for %%O in (%%A %%B %%C %%D) do @if %%O GTR 255 @set ".ifc.c.err=%.ifc.v%: unknown host or keyword"
@goto :eof

@rem ifc.err(): N in env:.ifc.rc
@rem   reportChangeError(messageIn.ifc.c.err)
:.ifc.err
@for /f "delims=" %%E in ("%.ifc.c.err%") do @echo(%~n0: %%E>&2
  @if "%.ifc.rc%" == "0" (@set ".ifc.rc=2")
@goto :eof

@rem ifc.lenMask(): S in env:.ifc.c.mask
@rem   prefixLengthToNetmask(lengthIn.ifc.c.len)
:.ifc.len.mask
@set ".ifc.v=%.ifc.c.len%"&@call :.ifc.kind
  @if NOT "%.ifc.k%" == "num" (@set ".ifc.c.err=/%.ifc.c.len%: bad prefix length"&@goto :eof)
  @if %.ifc.c.len% GTR 32 (@set ".ifc.c.err=/%.ifc.c.len%: bad prefix length"&@goto :eof)
@set ".ifc.c.mask="
@for %%O in (0 8 16 24) do @call :.ifc.len.oct %%O
@set ".ifc.c.mask=%.ifc.c.mask:~1%"
@goto :eof
  :.ifc.len.oct
@set /a ".ifc.t=%.ifc.c.len%-%~1"
  @if %.ifc.t% GTR 8 (@set ".ifc.t=8")
  @if %.ifc.t% LSS 0 (@set ".ifc.t=0")
@set /a ".ifc.t=(255<<(8-%.ifc.t%))&255"
@set ".ifc.c.mask=%.ifc.c.mask%.%.ifc.t%"
@goto :eof

@rem ifc.doDhcp(): N in env:.ifc.rc
@rem   switchInterfaceToDhcp(nameIn.ifc.name)
:.ifc.do.dhcp
  @if defined .ifc.dry (@echo(netsh interface ip set address "%.ifc.name%" dhcp&@goto :eof)
@"%WinDir%\System32\netsh.exe" interface ip set address "%.ifc.name%" dhcp
  @if errorlevel 1 (@set ".ifc.rc=1")
@goto :eof

@rem ifc.doAddr(): N in env:.ifc.rc
@rem   setStaticAddressKeepingGateway(nameIn.ifc.name)
:.ifc.do.addr
@call set ".ifc.t=%%.ifc.ip[%.ifc.f%]%%"
  @if NOT defined .ifc.c.ip (@set ".ifc.c.ip=%.ifc.t%")
  @if NOT defined .ifc.c.ip (@set ".ifc.c.err=%.ifc.name%: no address to apply the netmask to"&@call :.ifc.err&@goto :eof)
@call set ".ifc.t=%%.ifc.mask[%.ifc.f%]%%"
  @if NOT defined .ifc.c.mask (@set ".ifc.c.mask=%.ifc.t%")
  @if NOT defined .ifc.c.mask (@call :.ifc.classful)
@call set ".ifc.c.gw=%%.ifc.gw[%.ifc.f%]%%"
  @if defined .ifc.c.gw (@set ".ifc.c.gw=%.ifc.c.gw% 1") else (@set ".ifc.c.gw=none")
  @if defined .ifc.dry (@echo(netsh interface ip set address "%.ifc.name%" static %.ifc.c.ip% %.ifc.c.mask% %.ifc.c.gw%&@goto :eof)
@"%WinDir%\System32\netsh.exe" interface ip set address "%.ifc.name%" static %.ifc.c.ip% %.ifc.c.mask% %.ifc.c.gw%
  @if errorlevel 1 (@set ".ifc.rc=1")
@goto :eof
  :.ifc.classful
@for /f "tokens=1 delims=." %%A in ("%.ifc.c.ip%") do @set ".ifc.t=%%A"
@set ".ifc.c.mask=255.255.255.0"
  @if %.ifc.t% LSS 192 (@set ".ifc.c.mask=255.255.0.0")
  @if %.ifc.t% LSS 128 (@set ".ifc.c.mask=255.0.0.0")
@goto :eof

@rem ifc.doState(): N in env:.ifc.rc
@rem   enableOrDisableInterface(nameIn.ifc.name)
:.ifc.do.state
  @if defined .ifc.dry (@echo(netsh interface set interface name="%.ifc.name%" admin=%.ifc.c.state%&@goto :eof)
@"%WinDir%\System32\netsh.exe" interface set interface name="%.ifc.name%" admin=%.ifc.c.state%
  @if errorlevel 1 (@set ".ifc.rc=1")
@goto :eof

@rem ifc.clean(): void
@rem   removeCommandVariables()
:.ifc.clean
@for %%P in (.ifc. argv[ argk[) do @for /f "delims==" %%V in ('@set %%P 2^>NUL') do @set "%%V="
@set "argc="
@goto :eof

@rem argp.parse(args...): goto main
@rem   parseCommandLineArgumentsInCallerFrame(commandLine)
:.argp.parse
@set ".argp.src=%~f0"&@set ".argp.name=%~n0"&@set ".argp.cli="
  @if NOT exist "%~f0" (@for %%E in (.cmd .bat) do @if exist "%~f0%%E" @set ".argp.src=%~f0%%E")
  :.argp.parse.init
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.begin
  @if defined .argp.err (@goto .argp.parse.fail)
  :.argp.parse.cap
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.cap.pre
@(
  @echo on
  @for %%# in (%%#) do rem # %1 #
) >"%.argp.tmp%"
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.cap.post
  @if defined .argp.end (@goto .argp.parse.run)
@shift /1
@goto .argp.parse.cap
  :.argp.parse.run
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.step
  @if defined .argp.err (@goto .argp.parse.fail)
  @if defined .argp.done (@goto .argp.parse.done)
@call :%.argp.hit%
  @if defined .argp.halt (@set ".argp.halt="&@goto .std.err.out)
@goto .argp.parse.run
  :.argp.parse.done
  @if defined .argp.cli (@echo(argc=%argc%&@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.clean&@set "ERRORLEVEL=0"&@goto .std.err.out)
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.clean
@goto main
  :.argp.parse.fail
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.fail.out
@goto .std.err.out

@rem argp.next(): void
@rem   returnFromHandlerToParser()
:.argp.next
@goto :eof

@rem argp.stop(): void in env:.argp.halt
@rem   endProgramFromHandler()
:.argp.stop
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.clean all
@set ".argp.halt=1"&@goto :eof

@rem argp.take(): goto .argp.ret
@rem   takeValueForHandler()
:.argp.take
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.pop
@goto %.argp.ret%

@rem argp.peek(): goto .argp.ret
@rem   lookAtNextWordForHandler()
:.argp.peek
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.look
@goto %.argp.ret%

@rem argp.need(): void in env:.argp.halt ERRORLEVEL
@rem   failForMissingValue()
:.argp.need
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.need.err
  :.argp.fail
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.fail.out
@set ".argp.halt=1"&@goto :eof

@rem std.errOut(): N in env:ERRORLEVEL
@rem   returnFrozenErrorLevel()
:.std.err.out
  @set "ERRORLEVEL="&@call "%WinDir%\System32\cmd.exe" /D /K @exit /B %ERRORLEVEL%
