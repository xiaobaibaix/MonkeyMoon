import ctypes
from ctypes import c_double, c_void_p, Structure


class CGPoint(Structure):
    _fields_ = [("x", c_double), ("y", c_double)]


lib = ctypes.CDLL(
    "/System/Library/Frameworks/ApplicationServices.framework/ApplicationServices"
)
lib.CGEventCreate.restype = c_void_p
lib.CGEventCreate.argtypes = [c_void_p]
lib.CGEventGetLocation.restype = CGPoint
lib.CGEventGetLocation.argtypes = [c_void_p]

ev = lib.CGEventCreate(None)
p = lib.CGEventGetLocation(ev)
print(f"cursor: {p.x:.1f},{p.y:.1f}")
