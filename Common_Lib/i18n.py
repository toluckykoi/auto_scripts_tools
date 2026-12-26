# -*- coding: utf-8 -*-
"""中英文语言检测与文案选择。

默认中文；系统没有中文环境（无 zh_CN.UTF-8 locale、终端非 UTF-8、
本地会话无中文字体）时自动切换为英文。
可通过环境变量手动指定: AST_LANG=zh 或 AST_LANG=en
"""
import locale
import os
import shutil
import subprocess
import sys


def _has_locale(name):
    try:
        r = subprocess.run(["locale", "-a"], stdout=subprocess.PIPE,
                           stderr=subprocess.DEVNULL, universal_newlines=True, timeout=5)
        for line in r.stdout.splitlines():
            low = line.strip().lower()
            if low in (name.lower() + ".utf-8", name.lower() + ".utf8"):
                return True
    except Exception:
        pass
    return False


def _is_utf8_locale():
    try:
        enc = locale.getpreferredencoding(False) or ""
        if enc:
            return "utf" in enc.lower()
    except Exception:
        pass
    for var in ("LC_ALL", "LC_CTYPE", "LANG"):
        val = os.environ.get(var, "")
        if val:
            return "utf-8" in val.lower() or "utf8" in val.lower()
    return False


def _ensure_utf8_output():
    for stream in (sys.stdout, sys.stderr):
        try:
            if hasattr(stream, "reconfigure"):
                stream.reconfigure(encoding="utf-8", errors="replace")
        except Exception:
            pass


def _switch_to_utf8_locale():
    """当前 locale 非 UTF-8 时，尝试切换到系统可用的 UTF-8 locale。"""
    for var in ("LC_ALL", "LC_CTYPE"):
        os.environ.pop(var, None)
    switched = False
    if _has_locale("zh_CN"):
        os.environ["LANG"] = "zh_CN.UTF-8"
        switched = True
    elif _has_locale("C"):
        os.environ["LANG"] = "C.UTF-8"
        switched = True
    elif _has_locale("en_US"):
        os.environ["LANG"] = "en_US.UTF-8"
        switched = True
    try:
        locale.setlocale(locale.LC_ALL, "")
    except Exception:
        pass
    _ensure_utf8_output()
    return switched


def _has_zh_font():
    fc = shutil.which("fc-list")
    if not fc:
        return True  # 无法检测时不做降级
    try:
        r = subprocess.run([fc, ":lang=zh"], stdout=subprocess.PIPE,
                           stderr=subprocess.DEVNULL, universal_newlines=True, timeout=5)
        return bool(r.stdout.strip())
    except Exception:
        return True


def _detect():
    has_zh = _has_locale("zh_CN")
    utf8_ok = _is_utf8_locale()
    if not utf8_ok:
        utf8_ok = _switch_to_utf8_locale()
    # 环境变量手动指定优先
    lang = os.environ.get("AST_LANG", "").strip().lower()
    if lang.startswith("zh"):
        return "zh"
    if lang.startswith("en"):
        return "en"
    # 默认中文: 系统安装有 zh_CN.UTF-8 locale 且当前终端编码为 UTF-8
    if not (has_zh and utf8_ok):
        return "en"
    # 本地会话 (非 SSH) 若没有中文字体，中文会显示为方块 -> 英文
    if not os.environ.get("SSH_CONNECTION") and not os.environ.get("SSH_TTY"):
        if not _has_zh_font():
            return "en"
    return "zh"


try:
    UI_LANG = _detect()
except Exception:
    _lang = os.environ.get("AST_LANG", "").strip().lower()
    if _lang.startswith("zh"):
        UI_LANG = "zh"
    elif _lang.startswith("en"):
        UI_LANG = "en"
    else:
        UI_LANG = "zh" if _has_locale("zh_CN") else "en"


def t(zh, en):
    """根据当前界面语言返回中文或英文文案。"""
    return en if UI_LANG == "en" else zh
