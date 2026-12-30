import 'dart:ffi';
import 'package:ffi/ffi.dart';

final class _Luid extends Struct {
  @Uint32()
  external int lowPart;
  @Int32()
  external int highPart;
}

final class _TokenPrivileges extends Struct {
  @Uint32()
  external int privilegeCount;
  external _Luid luid;
  @Uint32()
  external int attributes;
}

final class _MemoryStatusEx extends Struct {
  @Uint32()
  external int dwLength;
  @Uint32()
  external int dwMemoryLoad;
  @Uint64()
  external int ullTotalPhys;
  @Uint64()
  external int ullAvailPhys;
  @Uint64()
  external int ullTotalPageFile;
  @Uint64()
  external int ullAvailPageFile;
  @Uint64()
  external int ullTotalVirtual;
  @Uint64()
  external int ullAvailVirtual;
  @Uint64()
  external int ullAvailExtendedVirtual;
}

typedef _GetCurrentProcessC = IntPtr Function();
typedef _GetCurrentProcessD = int Function();
typedef _OpenProcessTokenC = Int32 Function(IntPtr, Uint32, Pointer<IntPtr>);
typedef _OpenProcessTokenD = int Function(int, int, Pointer<IntPtr>);
typedef _GetTokenInformationC = Int32 Function(IntPtr, Int32, Pointer<Uint8>, Uint32, Pointer<Uint32>);
typedef _GetTokenInformationD = int Function(int, int, Pointer<Uint8>, int, Pointer<Uint32>);
typedef _CloseHandleC = Int32 Function(IntPtr);
typedef _CloseHandleD = int Function(int);
typedef _ShellExecuteWC = IntPtr Function(
    IntPtr, Pointer<Utf16>, Pointer<Utf16>, Pointer<Utf16>, Pointer<Utf16>, Int32);
typedef _ShellExecuteWD = int Function(
    int, Pointer<Utf16>, Pointer<Utf16>, Pointer<Utf16>, Pointer<Utf16>, int);
typedef _NtQueryTimerResolutionC = Int32 Function(
    Pointer<Uint32>, Pointer<Uint32>, Pointer<Uint32>);
typedef _NtQueryTimerResolutionD = int Function(
    Pointer<Uint32>, Pointer<Uint32>, Pointer<Uint32>);
typedef _NtSetTimerResolutionC = Int32 Function(Uint32, Uint8, Pointer<Uint32>);
typedef _NtSetTimerResolutionD = int Function(int, int, Pointer<Uint32>);
typedef _NtSetSystemInformationC = Int32 Function(Int32, Pointer<Int32>, Int32);
typedef _NtSetSystemInformationD = int Function(int, Pointer<Int32>, int);
typedef _LookupPrivilegeValueC = Int32 Function(
    Pointer<Utf16>, Pointer<Utf16>, Pointer<_Luid>);
typedef _LookupPrivilegeValueD = int Function(
    Pointer<Utf16>, Pointer<Utf16>, Pointer<_Luid>);
typedef _AdjustTokenPrivilegesC = Int32 Function(
    IntPtr, Uint8, Pointer<_TokenPrivileges>, Uint32, Pointer<Uint32>, Pointer<Uint32>);
typedef _AdjustTokenPrivilegesD = int Function(
    int, int, Pointer<_TokenPrivileges>, int, Pointer<Uint32>, Pointer<Uint32>);
typedef _GetSidSubAuthorityCountC = Pointer<Uint8> Function(Pointer<Uint8>);
typedef _GetSidSubAuthorityCountD = Pointer<Uint8> Function(Pointer<Uint8>);
typedef _GetSidSubAuthorityC = Pointer<Uint32> Function(Pointer<Uint8>, Uint32);
typedef _GetSidSubAuthorityD = Pointer<Uint32> Function(Pointer<Uint8>, int);
typedef _GlobalMemoryStatusExC = Int32 Function(Pointer<_MemoryStatusEx>);
typedef _GlobalMemoryStatusExD = int Function(Pointer<_MemoryStatusEx>);
typedef _SystemParametersInfoWC = Int32 Function(Uint32, Uint32, Pointer<Int32>, Uint32);
typedef _SystemParametersInfoWD = int Function(int, int, Pointer<Int32>, int);
typedef _OpenProcessC = IntPtr Function(Uint32, Int32, Uint32);
typedef _OpenProcessD = int Function(int, int, int);
typedef _SetProcessAffinityMaskC = Int32 Function(IntPtr, IntPtr);
typedef _SetProcessAffinityMaskD = int Function(int, int);
typedef _SetPriorityClassC = Int32 Function(IntPtr, Uint32);
typedef _SetPriorityClassD = int Function(int, int);

/// Windows 原生能力（dart:ffi）。
class WinNative {
  static final DynamicLibrary _kernel32 = DynamicLibrary.open('kernel32.dll');
  static final DynamicLibrary _advapi32 = DynamicLibrary.open('advapi32.dll');
  static final DynamicLibrary _ntdll = DynamicLibrary.open('ntdll.dll');
  static final DynamicLibrary _shell32 = DynamicLibrary.open('shell32.dll');
  static final DynamicLibrary _user32 = DynamicLibrary.open('user32.dll');

  static final _SystemParametersInfoWD _systemParametersInfo = _user32
      .lookupFunction<_SystemParametersInfoWC, _SystemParametersInfoWD>('SystemParametersInfoW');
  static final _OpenProcessD _openProcess =
      _kernel32.lookupFunction<_OpenProcessC, _OpenProcessD>('OpenProcess');
  static final _SetProcessAffinityMaskD _setProcessAffinityMask = _kernel32
      .lookupFunction<_SetProcessAffinityMaskC, _SetProcessAffinityMaskD>('SetProcessAffinityMask');
  static final _SetPriorityClassD _setPriorityClass =
      _kernel32.lookupFunction<_SetPriorityClassC, _SetPriorityClassD>('SetPriorityClass');

  static final _GetCurrentProcessD _getCurrentProcess =
      _kernel32.lookupFunction<_GetCurrentProcessC, _GetCurrentProcessD>('GetCurrentProcess');
  static final _CloseHandleD _closeHandle =
      _kernel32.lookupFunction<_CloseHandleC, _CloseHandleD>('CloseHandle');
  static final _OpenProcessTokenD _openProcessToken = _advapi32
      .lookupFunction<_OpenProcessTokenC, _OpenProcessTokenD>('OpenProcessToken');
  static final _GetTokenInformationD _getTokenInformation = _advapi32
      .lookupFunction<_GetTokenInformationC, _GetTokenInformationD>('GetTokenInformation');
  static final _ShellExecuteWD _shellExecute =
      _shell32.lookupFunction<_ShellExecuteWC, _ShellExecuteWD>('ShellExecuteW');
  static final _NtQueryTimerResolutionD _ntQueryTimer = _ntdll
      .lookupFunction<_NtQueryTimerResolutionC, _NtQueryTimerResolutionD>('NtQueryTimerResolution');
  static final _NtSetTimerResolutionD _ntSetTimer = _ntdll
      .lookupFunction<_NtSetTimerResolutionC, _NtSetTimerResolutionD>('NtSetTimerResolution');
  static final _NtSetSystemInformationD _ntSetSystemInformation = _ntdll
      .lookupFunction<_NtSetSystemInformationC, _NtSetSystemInformationD>('NtSetSystemInformation');
  static final _LookupPrivilegeValueD _lookupPrivilegeValue = _advapi32
      .lookupFunction<_LookupPrivilegeValueC, _LookupPrivilegeValueD>('LookupPrivilegeValueW');
  static final _AdjustTokenPrivilegesD _adjustTokenPrivileges = _advapi32
      .lookupFunction<_AdjustTokenPrivilegesC, _AdjustTokenPrivilegesD>('AdjustTokenPrivileges');
  static final _GetSidSubAuthorityCountD _getSidSubAuthorityCount = _advapi32
      .lookupFunction<_GetSidSubAuthorityCountC, _GetSidSubAuthorityCountD>('GetSidSubAuthorityCount');
  static final _GetSidSubAuthorityD _getSidSubAuthority = _advapi32
      .lookupFunction<_GetSidSubAuthorityC, _GetSidSubAuthorityD>('GetSidSubAuthority');
  static final _GlobalMemoryStatusExD _globalMemoryStatusEx =
      _kernel32.lookupFunction<_GlobalMemoryStatusExC, _GlobalMemoryStatusExD>('GlobalMemoryStatusEx');

  /// 当前进程是否已提权（管理员）。
  static bool isElevated() {
    final tok = calloc<IntPtr>();
    try {
      if (_openProcessToken(_getCurrentProcess(), 0x0008, tok) == 0) return false;
      try {
        final buf = calloc<Uint8>(4);
        final len = calloc<Uint32>();
        try {
          final ok = _getTokenInformation(tok.value, 20, buf, 4, len);
          if (ok == 0) return false;
          return buf.cast<Uint32>().value != 0;
        } finally {
          calloc.free(buf);
          calloc.free(len);
        }
      } finally {
        if (tok.value != 0) _closeHandle(tok.value);
      }
    } finally {
      calloc.free(tok);
    }
  }

  /// 当前进程令牌的完整性 RID（0x1000 低 / 0x2000 中 / 0x3000 高）；失败返回 -1。
  static int integrityRid() {
    final tok = calloc<IntPtr>();
    try {
      if (_openProcessToken(_getCurrentProcess(), 0x0008, tok) == 0) return -1;
      try {
        final len = calloc<Uint32>();
        try {
          _getTokenInformation(tok.value, 25, nullptr, 0, len);
          if (len.value == 0) return -1;
          final buf = calloc<Uint8>(len.value);
          try {
            if (_getTokenInformation(tok.value, 25, buf, len.value, len) == 0) return -1;
            final sid = buf.cast<IntPtr>().value;
            if (sid == 0) return -1;
            final sidPtr = Pointer<Uint8>.fromAddress(sid);
            final cntPtr = _getSidSubAuthorityCount(sidPtr);
            final cnt = cntPtr.value;
            if (cnt < 1) return -1;
            final p = _getSidSubAuthority(sidPtr, cnt - 1);
            return p.value;
          } finally {
            calloc.free(buf);
          }
        } finally {
          calloc.free(len);
        }
      } finally {
        _closeHandle(tok.value);
      }
    } finally {
      calloc.free(tok);
    }
  }

  /// ShellExecuteW 封装：verb 例如 open / runas。
  static bool shellExecute(String verb, String file, {String? params, String? directory}) {
    final verbP = verb.toNativeUtf16();
    final fileP = file.toNativeUtf16();
    Pointer<Utf16> paramsP = nullptr;
    Pointer<Utf16> dirP = nullptr;
    try {
      if (params != null && params.isNotEmpty) paramsP = params.toNativeUtf16();
      if (directory != null && directory.isNotEmpty) dirP = directory.toNativeUtf16();
      final r = _shellExecute(0, verbP, fileP, paramsP, dirP, 1);
      return r > 32;
    } finally {
      calloc.free(verbP);
      calloc.free(fileP);
      if (paramsP != nullptr) calloc.free(paramsP);
      if (dirP != nullptr) calloc.free(dirP);
    }
  }

  /// 请求或释放 0.5 ms 计时器分辨率。
  static ({int status, double currentMs}) setTimerResolution(bool enable) {
    final cur = calloc<Uint32>();
    try {
      final st = _ntSetTimer(5000, enable ? 1 : 0, cur);
      return (status: st, currentMs: cur.value / 10000.0);
    } finally {
      calloc.free(cur);
    }
  }

  static ({int status, double currentMs, double finestMs}) queryTimerResolution() {
    final min = calloc<Uint32>();
    final max = calloc<Uint32>();
    final cur = calloc<Uint32>();
    try {
      final st = _ntQueryTimer(min, max, cur);
      if (st != 0) return (status: st, currentMs: 0.0, finestMs: 0.0);
      return (
        status: 0,
        currentMs: cur.value / 10000.0,
        finestMs: max.value / 10000.0,
      );
    } finally {
      calloc.free(min);
      calloc.free(max);
      calloc.free(cur);
    }
  }

  static bool _enablePrivilege(String name) {
    final tok = calloc<IntPtr>();
    try {
      if (_openProcessToken(_getCurrentProcess(), 0x0028, tok) == 0) return false;
      try {
        final luid = calloc<_Luid>();
        final nameP = name.toNativeUtf16();
        try {
          if (_lookupPrivilegeValue(nullptr, nameP, luid) == 0) return false;
          final tp = calloc<_TokenPrivileges>();
          try {
            tp.ref.privilegeCount = 1;
            tp.ref.luid.lowPart = luid.ref.lowPart;
            tp.ref.luid.highPart = luid.ref.highPart;
            tp.ref.attributes = 0x00000002;
            return _adjustTokenPrivileges(tok.value, 0, tp, 0, nullptr, nullptr) != 0;
          } finally {
            calloc.free(tp);
          }
        } finally {
          calloc.free(luid);
          calloc.free(nameP);
        }
      } finally {
        _closeHandle(tok.value);
      }
    } finally {
      calloc.free(tok);
    }
  }

  /// 清理 Standby List。返回 NTSTATUS，>= 0 表示成功。
  static int purgeStandbyList() {
    _enablePrivilege('SeProfileSingleProcessPrivilege');
    final cmd = calloc<Int32>();
    try {
      cmd.value = 4; // MemoryPurgeStandbyList
      return _ntSetSystemInformation(0x50, cmd, 4);
    } finally {
      calloc.free(cmd);
    }
  }

  /// 读取鼠标加速（SPI_GETMOUSE）：threshold1 / threshold2 / acceleration。
  static ({bool ok, int threshold1, int threshold2, int acceleration}) getMouseParams() {
    final buf = calloc<Int32>(3);
    try {
      final ok = _systemParametersInfo(0x0003, 0, buf, 0);
      return (ok: ok != 0, threshold1: buf[0], threshold2: buf[1], acceleration: buf[2]);
    } finally {
      calloc.free(buf);
    }
  }

  /// 设置鼠标参数（SPI_SETMOUSE），并写入用户配置、广播变更。
  static bool setMouseParams(int threshold1, int threshold2, int acceleration) {
    final buf = calloc<Int32>(3);
    try {
      buf[0] = threshold1;
      buf[1] = threshold2;
      buf[2] = acceleration;
      return _systemParametersInfo(0x0004, 0, buf, 0x0003) != 0;
    } finally {
      calloc.free(buf);
    }
  }

  /// 设置进程 CPU 亲和性掩码（限制可用逻辑核心）。需要管理员权限。
  static bool setProcessAffinityMask(int pid, int mask) {
    final h = _openProcess(0x0200 | 0x1000, 0, pid); // PROCESS_SET_INFORMATION | PROCESS_QUERY_LIMITED_INFORMATION
    if (h == 0) return false;
    try {
      return _setProcessAffinityMask(h, mask) != 0;
    } finally {
      _closeHandle(h);
    }
  }

  /// 设置进程优先级类别（0x40 空闲 / 0x4000 低于正常 / 0x20 正常 / 0x8000 高于正常 / 0x80 高 / 0x100 实时）。
  static bool setProcessPriority(int pid, int priorityClass) {
    final h = _openProcess(0x0200 | 0x1000, 0, pid);
    if (h == 0) return false;
    try {
      return _setPriorityClass(h, priorityClass) != 0;
    } finally {
      _closeHandle(h);
    }
  }

  static ({double totalGb, double availGb}) memoryStatus() {
    final m = calloc<_MemoryStatusEx>();
    try {
      m.ref.dwLength = sizeOf<_MemoryStatusEx>();
      if (_globalMemoryStatusEx(m) == 0) return (totalGb: 0.0, availGb: 0.0);
      return (
        totalGb: m.ref.ullTotalPhys / 1073741824.0,
        availGb: m.ref.ullAvailPhys / 1073741824.0,
      );
    } finally {
      calloc.free(m);
    }
  }
}
