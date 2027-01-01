<h1 align="center">Computing Platform — From NAND Gates to a Working Compiler</h1>

<p align="center">
  A complete computer stack built from scratch: <b>digital logic → CPU → assembler → VM translator → Jack compiler</b>,<br>
  implemented in <b>HDL</b> and <b>C</b>, and tested layer by layer in automated CI.
</p>

<p align="center">
  <a href="https://github.com/yawamomensah/nand2tetris/actions/workflows/jack-tests.yml"><img src="https://github.com/yawamomensah/nand2tetris/actions/workflows/jack-tests.yml/badge.svg" alt="Native Nand2Tetris Tests"></a>
  <img src="https://img.shields.io/badge/software-C-blue" alt="C">
  <img src="https://img.shields.io/badge/hardware-HDL-orange" alt="HDL">
  <img src="https://img.shields.io/badge/curriculum-Nand2Tetris-lightgrey" alt="Nand2Tetris">
</p>

<p align="center">
  <a href="#-30-second-summary">Summary</a> ·
  <a href="#-architecture">Architecture</a> ·
  <a href="#-what-was-built">What was built</a> ·
  <a href="#-verification">Verification</a> ·
  <a href="#-quick-start">Quick start</a> ·
  <a href="#-what-this-demonstrates">Skills</a> ·
  <a href="#-key-design-decisions">Design decisions</a> ·
  <a href="#-deep-dives">Deep dives</a>
</p>

---

## ⚡ 30-Second Summary

- **What:** Every layer of a computer, built bottom-up. Logic gates, ALU, memory and a CPU in HDL. Assembler, VM translator and a full Jack compiler in C.
- **Proof it works:** my compiler's output plays **Pong** (below, in the web IDE's VM Emulator), and CI runs tests for every layer on each push.
- **Verification:** checked against the course-supplied tests and tools, plus behaviour tests I added where the course has none (code generation).
- **Engineering style:** Hand-built infrastructure in C (hash tables, string utilities, zero-copy tokenizer), fail-fast error handling, strict separation between pipeline stages.

<p align="center">
  <img src="assets/pong.gif" width="800" alt="A scripted Pong session in the Nand2Tetris web IDE: two hits, then Game Over">
  <br>
  <sub><b>Pong, compiled by my Jack compiler, running in the Nand2Tetris web IDE's VM Emulator</b> with its built-in OS.</sub>
</p>

---

## 🏗 Architecture

**Software toolchain** — how a high-level program becomes something the hardware can run:

```mermaid
flowchart LR
    A["Jack source"] -- "Jack Compiler (C)" --> B["VM bytecode"]
    B -- "VM Translator (C)" --> C["Hack assembly"]
    C -- "Assembler (C)" --> D["Machine code"]
    D -- "executes on" --> E["Hack computer"]
```

**Hardware** — built from a single primitive (NAND):

```mermaid
flowchart LR
    N["NAND"] --> G["Logic gates"] --> AL["Adders and ALU"] --> F["Flip-flops and registers"] --> R["RAM and PC"] --> CPU["CPU"] --> E["Hack computer"]
```

---

## 🧱 What Was Built

| Layer | Implementation | Language | Verified by |
|---|---|:---:|---|
| Boolean logic gates | NAND, AND, OR, NOT, XOR, MUX, DMUX and all variants | HDL | Hardware Simulator |
| Combinational chips | Half adder, full adder, ALU, multiplexers | HDL | Hardware Simulator |
| Sequential chips | D flip-flop, registers, RAM8 through RAM16K, PC | HDL | Hardware Simulator |
| CPU | Complete Hack CPU with A/D registers, ALU, PC | HDL | Hardware Simulator |
| Memory | ROM, RAM, Screen, Keyboard mapped memory | HDL | Computer tests (`Memory.tst` is not run in CI) |
| Assembler | Two-pass assembler with symbol resolution | C | Comparison with the supplied assembler + CPU Emulator |
| VM Translator | Stack-based bytecode to assembly translator | C | CPU Emulator |
| Jack Tokenizer | Lexical analyser: source text to typed token stream | C | Expected XML diff |
| Jack Parser | Recursive descent parser with XML parse tree output | C | Expected XML diff |
| Jack Compiler | Full code generation: Jack source to VM bytecode | C | Behaviour tests in the VM Emulator |

---

## ✅ Verification

GitHub Actions runs the native test workflow on pushes, pull requests, and manual dispatches.

```mermaid
flowchart LR
    P["Push / PR / manual run"] --> I["Install official tools<br/>SHA-256 verified"]
    I --> F["Fetch course fixtures<br/>pinned revision"]
    F --> B["Build C programs"]
    B --> T["Run all test suites"]
    T --> R["Pass / fail"]
```

| Component | What is checked |
|---|---|
| **HDL hardware** | Hardware Simulator runs the supplied test scripts and compares against the supplied comparison files |
| **Assembler** | Output for the seven chapter 6 programs is compared with the supplied assembler. `Mult.asm` is also assembled and run in the CPU Emulator |
| **VM translator** | Stack arithmetic, memory access, program flow, and function-call fixtures, including multi-file directory translation. The generated assembly runs in the CPU Emulator and is compared with expected results |
| **Tokenizer and parser** | Output for the parser fixtures is compared with the supplied expected XML files |
| **Jack compiler** | `ConvertToBin` is checked against hand-worked values. `ComplexArrays`, `Average`, `Pong` and `Square` are compared screen for screen with the supplied compiler's build. `Seven` has its output checked |

> **Scope note:** these tests cover the course programs. The full chain is not yet tested on the CPU with a program as large as `Pong`.

---

## 🚀 Quick Start

CI builds with the same strict flags (see `tests/*.sh`), so any compiler warning fails the run.

```bash
git clone https://github.com/yawamomensah/nand2tetris && cd nand2tetris
mkdir -p bin

# Assembler and VM translators
cc -std=gnu11 -Wall -Werror -Wextra -pedantic 06/*.c -o bin/assembler
cc -std=gnu11 -Wall -Werror -Wextra -pedantic 07/*.c -o bin/vmtranslator07   # single .vm file
cc -std=gnu11 -Wall -Werror -Wextra -pedantic 08/*.c -o bin/vmtranslator08   # .vm file or directory, with bootstrap

# Jack parser and compiler
cc -std=c11 -Wall -Werror -Wextra -pedantic 09/*.c -o bin/jack-parser
cc -std=c11 -Wall -Werror -Wextra -pedantic 10/*.c -o bin/jack-compiler
```

**Run them**

```bash
./bin/assembler Prog.asm             # writes Prog.hack
./bin/vmtranslator08 Prog.vm         # writes Prog.asm (or pass a directory)
./bin/jack-parser path/to/Project    # .jack file or directory, writes XML parse trees
./bin/jack-compiler path/to/Project  # .jack file or directory, writes VM code
```

<details>
<summary><b>Run the full test suite locally</b></summary>

&nbsp;

Requires Java 17, the [official Nand2Tetris tools](https://www.nand2tetris.org/software), and a checkout of the [official projects repo](https://github.com/nand2tetris/projects).

```bash
export N2T_TOOLS_DIR=/path/to/nand2tetris/tools
export N2T_PROJECTS_DIR=/path/to/official-projects/projects

tests/assembly-vm-tests.sh   # assembler + VM translators
tests/hardware-tests.sh      # HDL chips
tests/jack-projects.sh       # tokenizer, parser, compiler
tests/codegen-tests.sh       # compiled program behaviour
```

</details>

---

## 🎯 What This Demonstrates

| Skill area | Evidence in this repo |
|---|---|
| **Systems programming in C** | Hand-written hash tables, in-place string utilities (`memmove`), dynamic arrays with geometric growth, zero-copy token slices |
| **Compiler construction** | Tokenizer → recursive descent parser → symbol table → VM code generation |
| **Runtime and calling conventions** | Full function call/return frame handling, bootstrap code, multi-file program translation |
| **Computer architecture** | Gates to a working CPU and memory system, in HDL |
| **Testing and reproducibility** | CI with checksum-verified tools and fixtures pinned to a fixed revision |
| **Defensive engineering** | Fail-fast error handling with diagnostics, integer overflow detection against 16-bit bounds |

---

## 🧭 Key Design Decisions

| Decision | Why |
|---|---|
| **djb2 hash table with chaining** (assembler symbols, VM command table) | O(1) lookup with minimal code, built from scratch |
| **Tokens as slices** (pointer + length into the source buffer) | No allocation or copy per token |
| **Dispatch table on first character** + `bsearch` for keywords | Collapses branching in the scan loop into one cache-friendly decision |
| **Linear search in the compiler symbol table**, scanning newest-first | Jack scopes are small, so hashing would be overhead. Variables nearest the point of use are found first |
| **Strict stage separation** (tokenizer / parser / code writer) | Each stage has one job and a clean contract. New VM commands only touch the lookup table and code writer |
| **Fail-fast error handling** | Errors are reported to `stderr` with a non-zero exit code. Known gap: the assembler does not yet reject programs larger than the ROM |

---

## 🔬 Deep Dives

Expand any section for implementation detail.

<details>
<summary><b>Assembler (C)</b> — two-pass, symbol resolution</summary>

&nbsp;

A two-pass assembler that translates Hack assembly into binary machine code.

**First pass:** scans the source building a symbol table of label declarations and their ROM addresses, using a custom djb2 hash table with chaining.

**Second pass:** translates each instruction, resolving symbols through the table from the first pass. A-instructions become 16-bit values. C-instructions are encoded by decomposing their destination, computation, and jump fields into the correct bit patterns.

**Built from scratch:**
- djb2 hash table with chaining for O(1) symbol lookup
- Two-pass parser with clean separation between symbol resolution and instruction translation
- Fail-fast error handling: invalid instructions exit immediately with meaningful messages

</details>

<details>
<summary><b>VM Translator (C)</b> — arithmetic, memory segments, function calls</summary>

&nbsp;

A complete VM translator covering the Hack VM specification. It translates stack-based bytecode into Hack assembly and implements the virtual machine's execution model from the ground up: arithmetic, memory access, branching, and function calls.

### Pipeline

```
raw line → strip → tokenize → lookup → dispatch → codewriter → .asm output
```

Each stage has a single responsibility and a clean contract with the next. New VM commands are added to the lookup table and code writer without disturbing the surrounding architecture.

### Custom infrastructure

- **String library:** hand-written utilities including `strip` (in-place whitespace and comment removal via `memmove`) and a custom tokenizer using an anchor/scout two-pointer strategy with a small static vocabulary table.
- **Hash table:** djb2 (size 31, chaining) over a static `CommandEntry` ground-truth table covering the VM command set. It holds type, operation, and code generation metadata for the translator.
- **`string_to_int`:** custom integer parser with overflow detection against Hack's 16-bit bounds (`HACK_INT_MAX` / `HACK_INT_MIN`), trailing character validation, and preserved input state. It rejects malformed numeric literals before they can corrupt generated assembly.

### Arithmetic, logic, and memory access

- **Binary operations** (`add`, `sub`, `and`, `or`): parameterised `write_binary`, substituting only the ALU instruction string
- **Unary operations** (`neg`, `not`): `write_unary`
- **Comparison operations** (`eq`, `gt`, `lt`): unique label generation via a caller-owned counter passed as `int*`, producing `FunctionName$ret.i` symbols that avoid collisions in the flat assembly output
- **Memory segments:** `constant`, `static`, `local`, `argument`, `this`, `that`, `temp`, `pointer`, each with distinct address computation. `static` uses `Filename.i` symbols resolved at translation time

### Functions and calling convention

Implements the runtime environment that makes arbitrarily nested function execution possible on a flat stack machine.

**Stack frame at a call:**

```
   ┌─────────────────────┐ ◄── ARG  (SP − nArgs − 5)
   │  arg 0 … arg n-1    │
   ├─────────────────────┤
   │  return address     │
   │  saved LCL          │
   │  saved ARG          │
   │  saved THIS         │
   │  saved THAT         │
   ├─────────────────────┤ ◄── LCL  (SP at call)
   │  local 0 … local k  │
   └─────────────────────┘
```

**`write_function`:** emits the function entry label, then a local variable initialisation loop that pushes 0 onto the stack `n_locals` times.

**`write_call`:** complete frame setup sequence:
1. Push return address symbol (`CurrentFunction$ret.i`), loading the ROM address of the label into D via `D=A`
2. Push saved LCL, ARG, THIS, THAT, loading pointer values via `D=M`
3. Reposition ARG to `SP - nArgs - 5`, reaching back past the five saved values to the first argument
4. Reposition LCL to current SP, where the callee's local segment starts
5. Jump to callee entry label
6. Emit return address label, the instruction immediately following, where execution resumes after return

**`write_return`:** frame dismantling sequence:
1. Save frame base (`LCL`) to R13 before anything moves
2. Save return address (`*(LCL-5)`) to R14, before SP is repositioned
3. Reposition return value to `*ARG`, where the caller expects it
4. Restore SP to `ARG + 1`
5. Restore THAT, THIS, ARG, LCL from frame offsets in reverse order. LCL goes last since all offsets are computed relative to it
6. Jump via R14 to the saved return address

**Symbol naming** follows the VM specification:

| Symbol | Convention | Example |
|---|---|---|
| Function entry | `FunctionName` | `Foo.bar` |
| Branch label | `FunctionName$label` | `Foo.bar$LOOP` |
| Return address | `FunctionName$ret.i` | `Foo.bar$ret.0` |
| Static variable | `Filename.i` | `Foo.3` |

**Directory translation mode:** when passed a directory, the translator processes all `.vm` files into a single output assembly file. It emits bootstrap code (SP initialisation + `call Sys.init`) and preserves the correct function call structure across the entire program.

### Error handling

Fail fast throughout. Unrecognised commands, malformed input, invalid segment indices, integer overflow, and truncated lines are all caught at the earliest possible point with meaningful `stderr` messages and non-zero exit codes.

</details>

<details>
<summary><b>Jack Compiler (C)</b> — tokenizer, parser, symbol table, code generation</summary>

&nbsp;

A complete compiler for the Jack language: a front end for lexical analysis and parsing, plus symbol resolution and code generation.

### Pipeline

```
.jack source → tokenizer → token stream → parser → parse tree + VM code
```

The tokenizer and parser are strictly separated. The tokenizer's only job is to produce a flat, typed token stream from source text. The parser's only job is to impose grammatical structure on that stream and emit VM instructions as it walks the parse tree.

### Tokenizer

- **Token representation:** each token is a slice into the original source buffer (pointer + length), with no allocation or copy per token.
- **Character classification:** a dispatch table indexed on the first character of each token collapses the branching that would otherwise dominate the recognition loop into a single, cache-friendly decision tree.
- **Keyword discrimination:** at the identifier boundary, candidates are checked with `bsearch` against a sorted keywords array. Matches are promoted to their keyword token type, and the rest remain identifiers.
- **Token storage:** a flat array of structs with dynamic doubling reallocation. No pool allocator and no array of heap pointers, so the layout stays cache-friendly and the scan loop fast and predictable.
- **Two-pointer anchor/scout idiom:** drives the main scan loop. The anchor sits at the first character of the next token while the scout advances to find its boundary. Precondition checks minimise the cost of moving across whitespace and symbols while preserving correctness.

### Parser

A hand-written recursive descent parser structured directly from the Jack grammar. Each non-terminal maps to a function, and each function consumes exactly the tokens its production requires and returns the VM code it generates.

**Error handling** follows the same fail-fast discipline as the rest of the pipeline. A token that does not match the expected terminal exits immediately with the offending token, its position, and a clear diagnostic to help localize the grammar error.

### Symbol table

Two-scope flat array model: `ClassTable` (field/static) and `SubTable` (argument/local). Each is a fixed array of entry structs with slice-based name and type fields (pointer + length into the source buffer for names, and a compact kind/type encoding for variables).

Both lookup functions iterate from the most recently inserted entry backwards, so variables declared closest to the point of use are found first on average. This reduces comparisons in the common case without a heavier hash table for a language whose symbol tables stay small and local.

Linear search over the flat array is deliberate: Jack's scope sizes make hashing unnecessary overhead. A subroutine symbol table large enough to require hashing would indicate a poorly structured program rather than a real need for a more complex data structure.

### Code generation

**Subroutine kinds.** The kind (constructor/method/function) is captured into `ParserState` before parsing the keyword. The `function` declaration is deferred until all `var` declarations have been processed, then emitted in the correct position in the class output.

| Kind | Preamble |
|---|---|
| Constructor | `push field_count`, `call Memory.alloc 1`, `pop pointer 0` |
| Method | `push argument 0`, `pop pointer 0` |
| Function | none |

For methods, a hidden `this` entry is inserted into the subroutine table before parameter parsing, so explicit parameters receive correct indices starting from 1.

**Expressions.** `compileExpression` holds the binary operator in a temporary after consuming it, compiles the right-hand term, then emits the operator. Postfix ordering falls out naturally from the recursive descent structure and the generated VM stack discipline.

**Terms.** `compileTerm` handles all term forms: integer and string constants, keyword constants, unary operators, array indexing, subroutine calls, and parenthesized expressions.

| Keyword constant | Generated code |
|---|---|
| `null`, `false` | `push constant 0` |
| `true` | `push constant 0`, `not` |
| `this` | `push pointer 0` |

**Array assignment.** Uses a temp register to preserve the RHS value across the `pointer 1` assignment:

```
push base address → compile index → add → compile RHS
pop temp 0 → pop pointer 1 → push temp 0 → pop that 0
```

**Label generation.** `compileIf` and `compileWhile` each reserve two indices from a persistent `label_count` in `ParserState` at function entry, before any recursive `compileStatements` call. This keeps all generated labels in the same namespace and avoids collisions when control flow is nested.

**Void returns and discarded values.** `compileReturn` pushes `constant 0` before emitting `return` when the next token is `;`. `compileDo` pops the discarded return value into `temp 0` after every subroutine call to maintain the stack discipline required by the VM.

**Segment mapping.** `emit_push` / `emit_pop` centralise the kind-to-segment mapping:

| Symbol kind | VM segment |
|---|---|
| `T_STATIC` | `static` |
| `T_FIELD` | `this` |
| `T_ARG` | `argument` |
| `T_VAR` | `local` |

</details>

---

## 💡 The Takeaway

> **Constraints are not obstacles to elegant solutions. They are the source of them.**
> The Hack architecture's minimal instruction set forces you to understand abstractions at a much deeper level. You don't just assemble instructions; you reason about the machine model itself. This isn't something you understand by reading about it. It becomes visible when you implement it.

I chose the Nand2Tetris curriculum as the project framework because its supplied test suites and tools provide third-party, objective verification of my implementations. The curriculum supplies the sequence, fixtures, and reference tools. The focus here is on the implementations and how their layers work together.

---

## 📁 Repository Structure

| Folder | Focus | Language |
|---|---|:---:|
| [`01`](./01) | Boolean Logic | HDL |
| [`02`](./02) | Boolean Arithmetic | HDL |
| [`03`](./03) | Sequential Logic | HDL |
| [`04`](./04) | Machine Language | Hack asm |
| [`05`](./05) | Computer Architecture | HDL |
| [`06`](./06) | Assembler | C |
| [`07`](./07) | VM Translator Part I | C |
| [`08`](./08) | VM Translator Part II | C |
| [`09`](./09) | Jack Tokenizer and Parser | C |
| [`10`](./10) | Jack Compiler Back-End | C |
| [`tests`](./tests) | CI test scripts and fixtures | Shell, C |

---

## 📚 References

- Nisan & Schocken, *The Elements of Computing Systems* (Nand2Tetris)
- Bryant & O'Hallaron, *Computer Systems: A Programmer's Perspective* (CS:APP)
- Kernighan & Ritchie, *The C Programming Language* (K&R 2nd edition)
- Petzold, *Code: The Hidden Language of Computer Hardware and Software*
