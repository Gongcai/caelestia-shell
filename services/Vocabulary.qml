pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.utils

Singleton {
    id: root

    readonly property int maxHistory: 50
    readonly property var books: [
        {
            id: "cet46",
            name: qsTr("CET-4 + CET-6"),
            description: qsTr("College English core vocabulary"),
            file: "cet46.json",
            wordCount: 3920
        },
        {
            id: "kaoyan",
            name: qsTr("Kaoyan"),
            description: qsTr("Postgraduate entrance exam vocabulary"),
            file: "kaoyan.json",
            wordCount: 3726
        },
        {
            id: "ielts",
            name: qsTr("IELTS"),
            description: qsTr("Academic and general training vocabulary"),
            file: "ielts.json",
            wordCount: 3575
        },
        {
            id: "toefl",
            name: qsTr("TOEFL"),
            description: qsTr("University English vocabulary"),
            file: "toefl.json",
            wordCount: 4264
        },
        {
            id: "gre",
            name: qsTr("GRE"),
            description: qsTr("Graduate record exam vocabulary"),
            file: "gre.json",
            wordCount: 6513
        }
    ]
    readonly property var fallbackWords: [{
            word: "abandon",
            phonetic: "/əˈbændən/",
            trans: "v. 放弃，遗弃；n. 放任"
        }]

    property string selectedBookId: "cet46"
    readonly property var currentBook: books.find(b => b.id === selectedBookId) ?? books[0]
    readonly property var words: _words
    readonly property int wordCount: words.length
    readonly property bool loading: _loading
    readonly property var history: _history
    readonly property int historyIndex: _historyIndex
    readonly property var currentWord: _currentWord
    readonly property string compactText: {
        const word = _currentWord;
        if (!word)
            return "";

        const parts = [word.word];
        if (word.phonetic)
            parts.push(word.phonetic);
        if (word.trans)
            parts.push(word.trans);
        return parts.join("  ");
    }
    property int revision: 0

    property var _words: []
    property bool _loading: true
    property var _history: []
    property int _historyIndex: -1
    property var _currentWord: null
    property bool _stateLoaded: false

    signal wordSwitched()

    function selectBook(id: string): void {
        if (!root.books.some(b => b.id === id))
            return;
        if (id === root.selectedBookId && root._words.length > 0 && !root._loading)
            return;

        root.selectedBookId = id;
        root._saveState();
        root._loadBook();
    }

    function nextRandom(): void {
        if (root._loading || root._words.length === 0)
            return;

        const pool = root._words;
        const size = pool.length;
        const recent = root._history.slice(-20).map(w => w.word);
        let chosen = null;

        if (size <= 25) {
            chosen = pool[Math.floor(Math.random() * size)];
        } else {
            for (let attempt = 0; attempt < 24; ++attempt) {
                const candidate = pool[Math.floor(Math.random() * size)];
                if (!recent.includes(candidate.word)) {
                    chosen = candidate;
                    break;
                }
            }
            if (!chosen)
                chosen = pool[Math.floor(Math.random() * size)];
        }

        if (!chosen)
            return;

        root._pushHistory(chosen);
        root._setWord(chosen);
        root.wordSwitched();
    }

    function next(): void {
        if (root._historyIndex < root._history.length - 1) {
            root._historyIndex++;
            root._setWord(root._history[root._historyIndex]);
            root.wordSwitched();
            return;
        }
        root.nextRandom();
    }

    function previous(): void {
        if (root._historyIndex > 0) {
            root._historyIndex--;
            root._setWord(root._history[root._historyIndex]);
            root.wordSwitched();
            return;
        }
        root.nextRandom();
    }

    function selectHistory(idx: int): void {
        if (idx < 0 || idx >= root._history.length)
            return;

        root._historyIndex = idx;
        root._setWord(root._history[idx]);
        root.wordSwitched();
    }

    function _setWord(word: var): void {
        root._currentWord = word;
        root.revision++;
    }

    function _pushHistory(word: var): void {
        const base = root._historyIndex >= 0 && root._historyIndex < root._history.length - 1 ? root._history.slice(0, root._historyIndex + 1) : root._history.slice();
        let nextHistory = base.concat([word]);
        if (nextHistory.length > root.maxHistory)
            nextHistory = nextHistory.slice(nextHistory.length - root.maxHistory);
        root._history = nextHistory;
        root._historyIndex = nextHistory.length - 1;
    }

    function _loadBook(): void {
        const book = root.currentBook;
        if (!book)
            return;

        root._loading = true;
        root._words = [];
        root._currentWord = null;
        root._history = [];
        root._historyIndex = -1;

        const path = `${Quickshell.shellDir}/assets/vocabulary/${book.file}`;
        if (bookFile.path !== path)
            bookFile.path = path;
        else
            bookFile.reload();
    }

    function _handleBookText(raw: string): void {
        let parsed = null;
        try {
            parsed = JSON.parse(raw);
        } catch (error) {
            console.warn(lc, `Unable to parse vocabulary data: ${error}`);
        }

        let list = [];
        if (Array.isArray(parsed))
            list = parsed.filter(item => item && typeof item.word === "string" && item.word.trim().length > 0 && typeof item.trans === "string" && item.trans.trim().length > 0);

        if (list.length === 0)
            list = root.fallbackWords;

        root._words = list;
        root._loading = false;
        root._history = [];
        root._historyIndex = -1;
        root.nextRandom();
    }

    function _handleBookFailed(err): void {
        if (!bookFile.path)
            return;

        console.warn(lc, `Unable to load vocabulary book "${root.selectedBookId}": ${err}`);
        root._words = root.fallbackWords;
        root._loading = false;
        root._history = [];
        root._historyIndex = -1;
        root.nextRandom();
    }

    function _handleStateText(raw: string): void {
        let id = "cet46";
        try {
            const data = JSON.parse(raw);
            if (data && typeof data.selectedBookId === "string" && root.books.some(b => b.id === data.selectedBookId))
                id = data.selectedBookId;
        } catch (error) {
            console.warn(lc, `Unable to parse vocabulary state: ${error}`);
        }

        root._stateLoaded = true;
        root.selectedBookId = id;
        root._loadBook();
    }

    function _handleStateFailed(err): void {
        if (err !== FileViewError.FileNotFound)
            console.warn(lc, `Unable to load vocabulary state: ${err}`);
        root._stateLoaded = true;
        root.selectedBookId = "cet46";
        root._loadBook();
    }

    function _saveState(): void {
        if (!root._stateLoaded)
            return;

        try {
            stateFile.setText(JSON.stringify({
                selectedBookId: root.selectedBookId
            }));
        } catch (error) {
            console.warn(lc, `Unable to save vocabulary state: ${error}`);
        }
    }

    Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", Paths.state])

    FileView {
        id: stateFile

        path: `${Paths.state}/vocabulary.json`
        atomicWrites: true
        printErrors: false
        onLoaded: root._handleStateText(text())
        onLoadFailed: err => root._handleStateFailed(err)
        onSaveFailed: err => console.warn(lc, `Unable to save vocabulary state: ${err}`)
    }

    FileView {
        id: bookFile

        printErrors: false
        onLoaded: root._handleBookText(text())
        onLoadFailed: err => root._handleBookFailed(err)
    }

    LoggingCategory {
        id: lc

        name: "caelestia.qml.services.vocabulary"
        defaultLogLevel: LoggingCategory.Info
    }
}
