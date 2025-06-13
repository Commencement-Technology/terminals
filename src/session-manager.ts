import { ChildProcess, spawn } from "child_process";
import { EventEmitter } from "events";
import * as fs from "fs";
import * as path from "path";
import * as os from "os";

export interface SessionOptions {
  shell?: string;
  cwd?: string;
  env?: Record<string, string>;
}

export interface SessionInfo {
  id: string;
  shell: string;
  cwd: string;
  status: "running" | "stopped" | "error";
  created: Date;
  lastActivity: Date;
}

class TerminalSession extends EventEmitter {
  private process: ChildProcess;
  private outputBuffer: string[] = [];
  private maxBufferLines = 1000;
  private sessionDir!: string;
  private outputFile!: fs.WriteStream;
  private created: Date;

  constructor(
    public readonly id: string,
    public readonly shell: string,
    public cwd: string,
    env: Record<string, string>
  ) {
    super();
    
    this.created = new Date();
    this.setupSessionDirectory();
    
    this.process = spawn(shell, ["-i"], {
      cwd,
      env: { ...process.env, ...env },
      stdio: ["pipe", "pipe", "pipe"]
    });

    this.setupEventHandlers();
  }

  private setupSessionDirectory(): void {
    const baseDir = path.join(os.tmpdir(), "mcp-terminals");
    this.sessionDir = path.join(baseDir, this.id);
    
    // Create session directory
    fs.mkdirSync(this.sessionDir, { recursive: true });
    
    // Create output file stream
    this.outputFile = fs.createWriteStream(path.join(this.sessionDir, "output.log"));
    
    // Write initial metadata
    this.updateMetadata();
  }

  private updateMetadata(): void {
    const metadata = {
      id: this.id,
      shell: this.shell,
      cwd: this.cwd,
      status: this.isAlive() ? "running" : "stopped",
      created: this.created.toISOString(),
      lastActivity: new Date().toISOString()
    };
    
    fs.writeFileSync(
      path.join(this.sessionDir, "metadata.json"),
      JSON.stringify(metadata, null, 2)
    );
  }

  private setupEventHandlers(): void {
    this.process.stdout?.on("data", (data) => {
      const output = data.toString();
      this.addToBuffer(output);
      this.emit("output", output);
    });

    this.process.stderr?.on("data", (data) => {
      const output = data.toString();
      this.addToBuffer(`[STDERR] ${output}`);
      this.emit("output", output);
    });

    this.process.on("close", (code) => {
      this.emit("close", code);
    });

    this.process.on("error", (error) => {
      this.emit("error", error);
    });
  }

  private addToBuffer(output: string): void {
    const lines = output.split("\n");
    this.outputBuffer.push(...lines);
    
    if (this.outputBuffer.length > this.maxBufferLines) {
      this.outputBuffer = this.outputBuffer.slice(-this.maxBufferLines);
    }
    
    // Write to file
    this.outputFile.write(output);
    this.updateMetadata();
  }

  async execute(command: string): Promise<string> {
    // Log the command being executed to the output file
    const commandLine = `$ ${command}\n`;
    this.outputFile.write(commandLine);
    this.addToBuffer(commandLine);
    
    return new Promise((resolve) => {
      let output = "";
      const startTime = Date.now();
      
      const onOutput = (data: string) => {
        output += data;
      };

      this.on("output", onOutput);
      
      // Send command
      this.process.stdin?.write(command + "\n");
      
      // Wait for output or timeout
      const timeout = setTimeout(() => {
        this.off("output", onOutput);
        resolve(output || "Command executed (no output captured)");
      }, 5000);

      // Simple heuristic: if no new output for 500ms, consider command done
      let lastOutputTime = startTime;
      const checkComplete = setInterval(() => {
        if (Date.now() - lastOutputTime > 500) {
          clearInterval(checkComplete);
          clearTimeout(timeout);
          this.off("output", onOutput);
          resolve(output);
        }
      }, 100);

      // Update last output time when we get data
      const originalOnOutput = onOutput;
      const wrappedOnOutput = (data: string) => {
        lastOutputTime = Date.now();
        originalOnOutput(data);
      };
      
      this.off("output", onOutput);
      this.on("output", wrappedOnOutput);
    });
  }

  getOutput(lines?: number): string {
    const outputLines = lines 
      ? this.outputBuffer.slice(-lines)
      : this.outputBuffer;
    return outputLines.join("\n");
  }

  getInfo(): SessionInfo {
    return {
      id: this.id,
      shell: this.shell,
      cwd: this.cwd,
      status: this.isAlive() ? "running" : "stopped",
      created: this.created,
      lastActivity: new Date()
    };
  }

  isAlive(): boolean {
    return this.process && !this.process.killed && this.process.exitCode === null;
  }

  destroy(): void {
    if (this.isAlive()) {
      this.process.kill("SIGTERM");
      setTimeout(() => {
        if (this.isAlive()) {
          this.process.kill("SIGKILL");
        }
      }, 5000);
    }
    
    // Close file stream
    this.outputFile.end();
    
    // Update metadata to show stopped status
    this.updateMetadata();
    
    // Clean up session directory after a delay
    setTimeout(() => {
      try {
        fs.rmSync(this.sessionDir, { recursive: true, force: true });
      } catch (error) {
        console.warn(`Failed to clean up session directory: ${error}`);
      }
    }, 5000);
    
    this.removeAllListeners();
  }
}

export class SessionManager {
  private sessions = new Map<string, TerminalSession>();
  private defaultSession?: string;

  createSession(id: string, options: SessionOptions = {}): SessionInfo {
    if (this.sessions.has(id)) {
      throw new Error(`Session '${id}' already exists`);
    }

    const session = new TerminalSession(
      id,
      options.shell || process.env.SHELL || "/bin/bash",
      options.cwd || process.cwd(),
      options.env || {}
    );

    this.sessions.set(id, session);
    
    if (!this.defaultSession) {
      this.defaultSession = id;
    }

    return session.getInfo();
  }

  getSession(id: string): TerminalSession {
    const session = this.sessions.get(id);
    if (!session) {
      throw new Error(`Session '${id}' not found`);
    }
    if (!session.isAlive()) {
      throw new Error(`Session '${id}' is not running`);
    }
    return session;
  }

  listSessions(): SessionInfo[] {
    return Array.from(this.sessions.values()).map(session => session.getInfo());
  }

  async executeInSession(sessionId: string, command: string): Promise<string> {
    const session = this.getSession(sessionId);
    return session.execute(command);
  }

  getSessionOutput(sessionId: string, lines?: number): string {
    const session = this.getSession(sessionId);
    return session.getOutput(lines);
  }

  destroySession(sessionId: string): boolean {
    const session = this.sessions.get(sessionId);
    if (!session) {
      return false;
    }

    session.destroy();
    this.sessions.delete(sessionId);

    if (this.defaultSession === sessionId) {
      this.defaultSession = this.sessions.keys().next().value;
    }

    return true;
  }

  setDefaultSession(sessionId: string): void {
    if (!this.sessions.has(sessionId)) {
      throw new Error(`Session '${sessionId}' not found`);
    }
    this.defaultSession = sessionId;
  }

  getDefaultSession(): string | undefined {
    return this.defaultSession;
  }

  cleanup(): void {
    for (const session of this.sessions.values()) {
      session.destroy();
    }
    this.sessions.clear();
  }
}
