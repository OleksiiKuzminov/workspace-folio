---
description: Scaffold a new FOLIO Eureka module to team conventions
argument-hint: <module-name> [spring|quarkus]
---

# Scaffold a new FOLIO module: $ARGUMENTS

Create a new FOLIO Eureka module skeleton following the workspace conventions.

Steps:
1. Parse `$ARGUMENTS` → module name and stack (default `spring` if not given).
2. Confirm the target directory does not already exist under the workspace root.
3. Generate the skeleton:
   - **spring**: Java 21, Spring Boot 3, layered `controller/ → service/ → repository/`,
     Liquibase changelog under `src/main/resources/db/changelog/`, JUnit 5 + Mockito
     (strict stubbing) test scaffold. Wire the transactional-outbox pattern if the
     module publishes Kafka events.
   - **quarkus**: Java 21, Quarkus/Vert.x, `application.properties`, `@QuarkusTest`
     scaffold. No Spring idioms.
4. Add a per-repo `AGENTS.md` (stack, build/test command, neighbors) and a
   `CLAUDE.md` symlink → `AGENTS.md`.
5. Set the real build/test command (Maven vs Gradle) in `AGENTS.md` and, if used,
   the repo's `.workspace-test-cmd`.
6. Print a summary of what was created and the remaining manual steps
   (register the module in the relevant Application descriptor, add it to `repos.txt`).

Reference: `.claude/rules/spring-modules.md`, `.claude/rules/quarkus-sidecar.md`,
and `docs/eureka-platform-context.md`.
