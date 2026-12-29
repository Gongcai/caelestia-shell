pragma ComponentBehavior: Bound

// Adapted from Serpantinum's dock; modified for Caelestia Shell on 2026-10-18.
// Copyright (C) 2026 Illia Miroshnichenko. Licensed under AGPL-3.0-or-later;
// see third_party/serpantinum/NOTICE.md.

import QtQuick
import Quickshell
import qs.services

Variants {
    model: GameMode.enabled ? [] : Screens.screens

    Scope {
        required property ShellScreen modelData

        DockWindow {
            screen: modelData
        }
    }
}
