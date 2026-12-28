"""stacksample.py <pid> <symbol-folder> [samples]: a poor man's profiler for a process that sits at 100 % CPU.
Finds the busiest thread (user time grows most in 1 s), then suspends it `samples` times (50 ms apart), walks its stack with dbghelp (x64) and prints the function names (pdb files in
<symbol-folder>; modules of the process are loaded by SymInitialize). Windows only, standard library only. The process is never changed."""
import ctypes
import ctypes.wintypes as wt
import sys
import time

k32 = ctypes.WinDLL("kernel32", use_last_error=True)
dbg = ctypes.WinDLL("dbghelp")

PROCESS_ALL = 0x1F0FFF
THREAD_ALL = 0x1F03FF
TH32CS_SNAPTHREAD = 0x4
CONTEXT_FULL = 0x10000B

k32.OpenProcess.restype = wt.HANDLE
k32.OpenThread.restype = wt.HANDLE
k32.CreateToolhelp32Snapshot.restype = wt.HANDLE


class THREADENTRY32(ctypes.Structure):
    _fields_ = [("dwSize", wt.DWORD), ("cntUsage", wt.DWORD), ("th32ThreadID", wt.DWORD), ("th32OwnerProcessID", wt.DWORD), ("tpBasePri", wt.LONG), ("tpDeltaPri", wt.LONG), ("dwFlags", wt.DWORD)]


class ADDRESS64(ctypes.Structure):
    _fields_ = [("Offset", ctypes.c_uint64), ("Segment", wt.WORD), ("Mode", wt.DWORD)]


class KDHELP64(ctypes.Structure):
    _fields_ = [("Thread", ctypes.c_uint64), ("ThCallbackStack", wt.DWORD), ("ThCallbackBStore", wt.DWORD), ("NextCallback", wt.DWORD), ("FramePointer", wt.DWORD), ("KiCallUserMode", ctypes.c_uint64),
                ("KeUserCallbackDispatcher", ctypes.c_uint64), ("SystemRangeStart", ctypes.c_uint64), ("KiUserExceptionDispatcher", ctypes.c_uint64), ("StackBase", ctypes.c_uint64), ("StackLimit", ctypes.c_uint64),
                ("Reserved", ctypes.c_uint64 * 5)]


class STACKFRAME64(ctypes.Structure):
    _fields_ = [("AddrPC", ADDRESS64), ("AddrReturn", ADDRESS64), ("AddrFrame", ADDRESS64), ("AddrStack", ADDRESS64), ("AddrBStore", ADDRESS64), ("FuncTableEntry", ctypes.c_void_p),
                ("Params", ctypes.c_uint64 * 4), ("Far", wt.BOOL), ("Virtual", wt.BOOL), ("Reserved", ctypes.c_uint64 * 3), ("KdHelp", KDHELP64)]


class SYMBOL_INFO(ctypes.Structure):
    _fields_ = [("SizeOfStruct", wt.ULONG), ("TypeIndex", wt.ULONG), ("Reserved", ctypes.c_uint64 * 2), ("Index", wt.ULONG), ("Size", wt.ULONG), ("ModBase", ctypes.c_uint64), ("Flags", wt.ULONG),
                ("Value", ctypes.c_uint64), ("Address", ctypes.c_uint64), ("Register", wt.ULONG), ("Scope", wt.ULONG), ("Tag", wt.ULONG), ("NameLen", wt.ULONG), ("MaxNameLen", wt.ULONG), ("Name", ctypes.c_char * 512)]


class IMAGEHLP_LINE64(ctypes.Structure):
    _fields_ = [("SizeOfStruct", wt.DWORD), ("Key", ctypes.c_void_p), ("LineNumber", wt.DWORD), ("FileName", ctypes.c_char_p), ("Address", ctypes.c_uint64)]


def threads(pid):
    snap = k32.CreateToolhelp32Snapshot(TH32CS_SNAPTHREAD, 0)
    te = THREADENTRY32()
    te.dwSize = ctypes.sizeof(te)
    out = []
    ok = k32.Thread32First(snap, ctypes.byref(te))
    while ok:
        if te.th32OwnerProcessID == pid:
            out.append(te.th32ThreadID)
        ok = k32.Thread32Next(snap, ctypes.byref(te))
    k32.CloseHandle(snap)
    return out


def cpu(h):
    c, e, kt, ut = wt.FILETIME(), wt.FILETIME(), wt.FILETIME(), wt.FILETIME()
    k32.GetThreadTimes(h, ctypes.byref(c), ctypes.byref(e), ctypes.byref(kt), ctypes.byref(ut))
    return (kt.dwHighDateTime << 32 | kt.dwLowDateTime) + (ut.dwHighDateTime << 32 | ut.dwLowDateTime)


def main():
    pid = int(sys.argv[1])
    symdir = sys.argv[2]
    n = int(sys.argv[3]) if len(sys.argv) > 3 else 12
    hp = k32.OpenProcess(PROCESS_ALL, False, pid)
    if not hp:
        print("OpenProcess failed", ctypes.get_last_error())
        return 1
    dbg.SymSetOptions(0x2 | 0x4 | 0x10)  # undecorate, defer loads, load lines
    if not dbg.SymInitialize(hp, symdir.encode(), True):
        print("SymInitialize failed", ctypes.get_last_error())
        return 1
    tids = threads(pid)
    hs = {t: k32.OpenThread(THREAD_ALL, False, t) for t in tids}
    t0 = {t: cpu(h) for t, h in hs.items()}
    time.sleep(1.0)
    delta = sorted(((cpu(h) - t0[t], t) for t, h in hs.items()), reverse=True)
    print("busiest threads (100 ns units in 1 s):", [(d, t) for d, t in delta[:3]])
    busy = delta[0][1]
    h = hs[busy]
    buf = ctypes.create_string_buffer(1232 + 16)
    base = ctypes.addressof(buf)
    ctxaddr = (base + 15) & ~15
    counts = {}
    for i in range(n):
        k32.SuspendThread(h)
        ctypes.memset(ctxaddr, 0, 1232)
        ctypes.c_uint32.from_address(ctxaddr + 0x30).value = CONTEXT_FULL
        if not k32.GetThreadContext(h, ctypes.c_void_p(ctxaddr)):
            k32.ResumeThread(h)
            print("GetThreadContext failed", ctypes.get_last_error())
            continue
        rip = ctypes.c_uint64.from_address(ctxaddr + 0xF8).value
        rsp = ctypes.c_uint64.from_address(ctxaddr + 0x98).value
        rbp = ctypes.c_uint64.from_address(ctxaddr + 0xA0).value
        sf = STACKFRAME64()
        sf.AddrPC.Offset, sf.AddrPC.Mode = rip, 3
        sf.AddrFrame.Offset, sf.AddrFrame.Mode = rbp, 3
        sf.AddrStack.Offset, sf.AddrStack.Mode = rsp, 3
        frames = []
        for depth in range(48):
            if not dbg.StackWalk64(0x8664, hp, h, ctypes.byref(sf), ctypes.c_void_p(ctxaddr), None, dbg.SymFunctionTableAccess64, dbg.SymGetModuleBase64, None):
                break
            pc = sf.AddrPC.Offset
            if not pc:
                break
            si = SYMBOL_INFO()
            si.SizeOfStruct = ctypes.sizeof(SYMBOL_INFO) - 512 + 1
            si.MaxNameLen = 511
            disp = ctypes.c_uint64(0)
            name = "?"
            if dbg.SymFromAddr(hp, ctypes.c_uint64(pc), ctypes.byref(disp), ctypes.byref(si)):
                name = si.Name.decode("latin-1")
            ln = IMAGEHLP_LINE64()
            ln.SizeOfStruct = ctypes.sizeof(ln)
            d32 = wt.DWORD(0)
            where = ""
            if dbg.SymGetLineFromAddr64(hp, ctypes.c_uint64(pc), ctypes.byref(d32), ctypes.byref(ln)):
                where = " (%s:%d)" % ((ln.FileName or b"?").decode("latin-1").split("\\")[-1], ln.LineNumber)
            frames.append(name + where)
        k32.ResumeThread(h)
        top = " <- ".join(frames[:int(__import__("os").environ.get("DEPTH", "10"))])
        counts[top] = counts.get(top, 0) + 1
        time.sleep(0.05)
    for s, c in sorted(counts.items(), key=lambda x: -x[1]):
        print(c, "x", s)
    return 0


sys.exit(main())
