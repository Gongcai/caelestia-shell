pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.components.controls
import qs.services

Menu {
    id: root

    items: bookItems.instances

    onExpandedChanged: {
        if (root.expanded)
            root.active = root.items.find(item => item.modelData?.id === Vocabulary.selectedBookId) ?? root.items[0] ?? null;
    }

    onItemSelected: item => Vocabulary.selectBook((item as BookItem).modelData.id)

    Variants {
        id: bookItems

        model: Vocabulary.books

        BookItem {}
    }

    component BookItem: MenuItem {
        required property var modelData

        icon: modelData.id === Vocabulary.selectedBookId ? "check" : "menu_book"
        text: qsTr("%1 · %2 words").arg(modelData.name).arg(modelData.wordCount ?? 0)
    }
}
