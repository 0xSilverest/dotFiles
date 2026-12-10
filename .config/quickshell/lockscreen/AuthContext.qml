import Quickshell
import Quickshell.Services.Pam
import QtQuick

QtObject {
    id: root
    readonly property string username: Quickshell.env("USER") || "silverest"
    readonly property bool busy: conversation.active && !conversation.responseRequired
    readonly property bool responseVisible: conversation.responseRequired && conversation.responseVisible
    readonly property string prompt: conversation.responseRequired ? conversation.message : "PWD_"
    property string errorText: ""
    property string candidate: ""
    property bool hasCandidate: false
    signal unlocked()
    signal failed(string reason)
    signal clearInput()

    function submit(password) {
        if (conversation.active) {
            if (conversation.responseRequired)
                conversation.respond(password)
            return
        }
        errorText = ""
        candidate = password
        hasCandidate = true
        if (!conversation.start()) {
            candidate = ""
            hasCandidate = false
            errorText = "Could not start authentication"
            clearInput()
            failed(errorText)
        }
    }

    property PamContext conversation: PamContext {
        // Dedicated stack: no keyring/kwallet hooks, and pam_unix with
        // nodelay so a wrong password answers in ~200ms instead of 2s.
        config: "quickshell-lock"
        user: root.username
        onPamMessage: {
            if (responseRequired && root.hasCandidate) {
                var response = root.candidate
                root.candidate = ""
                root.hasCandidate = false
                respond(response)
            }
        }
        onCompleted: result => {
            root.candidate = ""
            root.hasCandidate = false
            root.clearInput()
            if (result === PamResult.Success) {
                root.errorText = ""
                root.unlocked()
            } else {
                root.errorText = result === PamResult.Failed
                    ? "Password not accepted" : "Authentication unavailable. Try again."
                root.failed(root.errorText)
            }
        }
    }
}
