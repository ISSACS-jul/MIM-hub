import QtQuick
import Quickshell
import Quickshell.Io
pragma Singleton

Singleton {
    id: root

    property var questions: []
    property var courses: []
    property var students: []
    property var config: ({})
    property var schedule: []
    property string activeTab: "bpmim"
    property string query: ""
    property var selectedQuestion: null
    property var selectedCourse: null
    property var selectedStudent: null
    property bool showAnswer: false
    property bool showDefinitivas: false
    property bool loading: false
    property bool panelOpen: false

    readonly property string scriptPath: Quickshell.env("HOME") + "/.config/quickshell/scripts/mim_reader.py"
    readonly property string evmimPath: Quickshell.env("HOME") + "/.local/share/com.evaluador.desktop/evmim_db.json"
    readonly property string bpmimPath: Quickshell.env("HOME") + "/.local/share/com.docente.bpmim/localstorage/tauri_localhost_0.localstorage"

    function refresh() {
        if (!readerProc.running) {
            root.loading = true;
            readerProc.running = true;
        }
    }

    function setTab(tab) {
        activeTab = tab;
        query = "";
        selectedQuestion = null;
        selectedCourse = null;
        selectedStudent = null;
        showAnswer = false;
        showDefinitivas = false;
    }

    readonly property var filteredQuestions: {
        const q = query.trim().toLowerCase();
        if (!q)
            return questions.slice(0, 30);
        const terms = q.split(/\s+/);
        const out = [];
        for (let i = 0; i < questions.length; i++) {
            const item = questions[i];
            let ok = true;
            for (let j = 0; j < terms.length; j++) {
                if (item.searchBlob.indexOf(terms[j]) === -1) {
                    ok = false;
                    break;
                }
            }
            if (ok) {
                out.push(item);
                if (out.length >= 40)
                    break;
            }
        }
        return out;
    }

    readonly property var filteredCourses: {
        const q = query.trim().toLowerCase();
        if (!q)
            return courses;
        return courses.filter(c => c.searchBlob.indexOf(q) !== -1);
    }

    readonly property var filteredStudents: {
        const q = query.trim().toLowerCase();
        if (!q)
            return students.slice(0, 30);
        const terms = q.split(/\s+/);
        const out = [];
        for (let i = 0; i < students.length; i++) {
            const s = students[i];
            let ok = true;
            for (let j = 0; j < terms.length; j++) {
                if (s.searchBlob.indexOf(terms[j]) === -1) {
                    ok = false;
                    break;
                }
            }
            if (ok) {
                out.push(s);
                if (out.length >= 40)
                    break;
            }
        }
        return out;
    }

    Connections {
        target: DropdownState
        function onCurrentChanged() {
            if (root.panelOpen) {
                root.showAnswer = false;
                root.showDefinitivas = false;
                root.refresh();
            }
        }
    }

    FileView {
        path: root.evmimPath
        watchChanges: true
        printErrors: false
        onFileChanged: root.refresh()
    }

    FileView {
        path: root.bpmimPath
        watchChanges: true
        printErrors: false
        onFileChanged: root.refresh()
    }

    Process {
        id: readerProc
        command: ["python3", root.scriptPath]
        stdout: StdioCollector {
            onStreamFinished: {
                root.loading = false;
                try {
                    const data = JSON.parse(this.text);
                    root.questions = Array.isArray(data.questions) ? data.questions : [];
                    root.schedule = Array.isArray(data.schedule) ? data.schedule : [];
                    if (data.evmim) {
                        root.courses = Array.isArray(data.evmim.courses) ? data.evmim.courses : [];
                        root.students = Array.isArray(data.evmim.students) ? data.evmim.students : [];
                        root.config = data.evmim.config || ({});
                    }
                } catch (e) {
                    console.warn("MimProvider parse error:", e);
                }
            }
        }
    }


    function saveScheduleList(list) {
        const payload = JSON.stringify({ blocks: list }, null, 2).replace(/'/g, "'\''");
        const cmd = "mkdir -p ~/.local/share/mim-hub && printf '%s\n' '" + payload + "' > ~/.local/share/mim-hub/horario.json";
        Quickshell.execDetached(["sh", "-c", cmd]);
        root.schedule = list;
        Qt.callLater(() => root.refresh());
    }

    function addScheduleBlock(day, start, end, course, subject, room) {
        const list = root.schedule.slice();
        list.push({
            id: "blk_" + Date.now(),
            day: Number(day),
            start: start.trim(),
            end: end.trim(),
            course: course.trim(),
            subject: subject.trim(),
            room: room.trim()
        });
        list.sort((a, b) => (a.day - b.day) || a.start.localeCompare(b.start));
        saveScheduleList(list);
    }

    function removeScheduleBlock(id) {
        const list = root.schedule.filter(item => item.id !== id);
        saveScheduleList(list);
    }

    Component.onCompleted: refresh()
}
