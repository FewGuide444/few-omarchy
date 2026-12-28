Ignore files for AI coding tools

These files list folders and file names that hold keys, seeds or wallet
files. They ask a tool to stay out of them.

They are not a lock. A tool can follow them, skip them, or read a file
through a command. The AI Agent Safety Fence (few-sandbox) is enforced by
the Linux kernel. Use these files as an extra layer, together with the fence.

cursorignore.txt
  Copy it into a project folder as .cursorignore for Cursor.

claudeignore.txt
  Claude Code uses permission rules in its settings instead of an ignore
  file. In ~/.claude/settings.json you can add deny rules such as:
    "permissions": { "deny": ["Read(~/.ssh/**)", "Read(~/.sparrow/**)", "Read(~/.bitcoin/**)"] }
  This pack does not edit your agent settings for you.

gitignore-global.txt
  Keeps these files out of git commits. To use it for all your repos:
    git config --global core.excludesfile ~/.config/git/ignore
  then add the lines from this file to ~/.config/git/ignore.
  This keeps secrets out of commits. It does not stop a program from reading them.

few.guide
