# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Layout

This directory is a single Salesforce DX project (`EinsteinProject`) of Salesforce Einstein / Agentforce examples. It began as an `sf project generate` template, and its `force-app/` holds source copied from an older project named `Einstein-AI` (git project `AgentForce`). That `Einstein-AI/` folder is no longer here, so this is the only copy of the source.

### Git and GitHub (as of 2026-12-03)

- Remote `origin` is the **public** repo https://github.com/thegeekycbs/ClaudeRepo. Anything pushed is visible to everyone, so check commits for secrets before pushing.
- History starts with one commit, `e3448bd` ("Initial commit"), on `main`. Branch `Staging` was created from it and is the current working branch. Both track their `origin` counterparts.
- The GitHub MCP server's token returns `403 Resource not accessible by personal access token` when it tries to create a repo or branch. It needs **Administration** and **Contents** read and write on ClaudeRepo before Claude can write through MCP. The `gh` CLI is not installed. `git push` over HTTPS needs the user's credentials, so ask the user how to authenticate. Never write a token into the git config or the remote URL.
- `.claude/settings.local.json` is in `.gitignore` and not committed.

- Tooling: ESLint 9 flat config (`eslint.config.js`), husky 9, sfdx-lwc-jest 7. Copied `.eslintrc.json` files are ignored by ESLint 9.
- Default org: `agentOrg` (`.sf/config.json`).
- Source API version is 59.0. There is no `manifest/` folder.
- `force-app/main/default` also has empty template folders (`applications`, etc.).
- `README.md` is the unmodified DX template. `.claude/commands/soql-query.md` provides `/soql-query`, and `.claude/commands/apex-trigger.md` provides `/apex-trigger <Object>`. `/apex-trigger` scaffolds a trigger and its handler at API version 65.0, which is not the project's 59.0.

`node_modules` is installed. If it goes missing, run `npm install` before linting or running LWC tests.

### Salesforce tooling for Claude (as of 2026-12-03)

- Don't set up the Salesforce DX MCP server (`@salesforce/mcp`). It reached end of life on 2026-11-02 (forcedotcom/mcp issue #46). The repo is archived, and npm marks `0.30.15` as deprecated. The project has no `.mcp.json`.
- Its replacement is the Claude Code plugin `salesforce-development` from github.com/forcedotcom/sf-skills. It holds about 40 skills (Apex, SOQL, deploy and retrieve, permission sets, Flows, and more) and its own MCP servers. It is installed (v2.5.0, from `claude-plugins-official`, 2026-12-03). Only the user can manage it, because Claude can't run `/plugin`. Check the setup with `/salesforce-development:setup`. It collects usage telemetry. Turn that off with `/salesforce-development:telemetry off`.
- It reads the target org from `SF_TARGET_ORG` / `SFDX_TARGET_ORG`, or failing those from `.sf/config.json` (`agentOrg`).
- Its hooks are bash scripts that call `python3`. Python 3.12 is installed per-user at `%LOCALAPPDATA%\Programs\Python\Python312`, which also has a `python3.exe` copy added by hand, because the python.org installer ships no `python3`. That folder has to come before `%LOCALAPPDATA%\Microsoft\WindowsApps` on PATH, or `python3` opens the Microsoft Store stub. If it doesn't, turn off the python/python3 App execution aliases in Windows Settings. The `sf-context detect` hook ran correctly under Git Bash with this setup.
- Its MCP servers `salesforce-api-context` and `salesforce-metadata-experts` are node proxies to `api.salesforce.com/platform/mcp/v1-beta.2` for `agentOrg`. They failed to connect in the session where the plugin was installed. Started by hand, `metadata-experts` connected without error, so restart Claude Code before digging further.
- Production deploys through the plugin stay blocked until the user replies `confirm production deploy to <alias>`.
- Until the plugin is installed, use the `sf` CLI commands below.

## Commands

```bash
npm run lint                  # ESLint over **/{aura,lwc}/**/*.js
npm test                      # LWC Jest unit tests (sfdx-lwc-jest)
npx sfdx-lwc-jest -- force-app/main/default/lwc/flexTemplateLwc   # single component's tests
npx sfdx-lwc-jest -- -t "test name"                               # single test by name
npm run test:unit:coverage
npm run prettier              # format cls/html/js/xml/etc. (prettier-plugin-apex + plugin-xml)
npm run prettier:verify

sf project deploy start -d force-app                 # deploy everything to the default org
sf project deploy start -m ApexClass:<Name>          # deploy one class
sf apex run test -n <TestClass> -r human -c -w 10    # run Apex tests with coverage
sf apex run -f scripts/apex/hello.apex
sf data query -f scripts/soql/account.soql
```

LWC Jest tests: `accountList` has three real tests. The `flexTemplateLwc` test is still the generated placeholder (`expect(1).toBe(1)`), so it verifies nothing about the component.

`npm run lint` passes. The unused `track` import in `flexTemplateLwc.js` was removed on 2026-12-03. `npm run prettier:verify` flags most of the repo, and `npm run prettier` would rewrite them all, so format only the files you touch (`npx prettier --write <file>`).

The husky pre-commit hook runs `lint-staged` (on staged files: prettier, eslint on aura/lwc JS, and related LWC Jest tests). It is not active yet because `core.hooksPath` is unset. `npm run prepare` should activate it. Once it is active, it will reformat every staged file with Prettier, and most files in the repo don't match Prettier's formatting yet. (Inferred from the config, not run.)

## Apex tests

The Apex test classes are `ReopenHighPriorityCasesBatchTest` (`ReopenHighPriorityCasesBatch` at 90% coverage) and `AccountListControllerTest` (`AccountListController` at 100%). Both passed in `agentOrg` on 2026-12-01, when the org was at 92% overall. `AccountListControllerTest` passed again on 2026-12-02 with the name search added. `AccountTriggerHandlerTest` (bulk insert and update tests for `AccountTrigger`) is committed, but there's no record of it being deployed to `agentOrg` or of its results (as of 2026-12-03). The other classes have no tests of their own. Deploying them to production, which requires 75% coverage, will need tests to be added.

## Architecture

Most Apex classes are **Agentforce / Einstein Copilot actions or Prompt Builder grounding sources**. They are not called by other code. They are exposed through `@InvocableMethod`, and the agent planner reads the `label` / `description` strings and the `@InvocableVariable(description=...)` strings at runtime to decide when to call an action and how to fill its inputs. Treat those strings as prompt text: changing them changes agent behavior.

- **Agent actions**: `CaseCopilot` (creates a Case and a FreshDesk ticket), `SoftDrinkOrderController`, `SoftDrinkOrderStatus`, `UserInfoHandler`, `ZipCodeName` (external callout, `callout=true`), `CaseUpdates` / `CaseUpdatesDataCloud` (assign a Case to a queue by DeveloperName; the Data Cloud variant also sets Priority). These two share the same invocable label. `SoftDrinkOrderController` does not set `Status__c` or `Order_Number__c`, and neither field has a default in its metadata. `SoftDrinkOrderStatus` looks orders up by `Order_Number__c`, so it can't find those orders unless something in the org fills the number in. `CaseCopilot`, `SoftDrinkOrderController`, `SoftDrinkOrderStatus` and `ZipCodeName` read only the first input in the list. `CaseUpdates*` loop over all of them, with SOQL and DML inside the loop.
- **Prompt template grounding**: `AccountSummaryPrompt` uses `CapabilityType='PromptTemplateType://einstein_gpt__recordSummary'` and takes `objectToSummarize` (Account). It throws unless given exactly one request. It returns text about Soft Drink orders and Cases that is merged into a record-summary prompt template.
- **Calling a prompt template from code**: `FlexTemplateController` (`@AuraEnabled`, called by LWC `flexTemplateLwc`) builds `ConnectApi.WrappedValue` inputs keyed `Input:<ApiName>` and calls `ConnectApi.EinsteinLLM.generateMessagesForPromptTemplate('Customer_Pitch', ...)`. The `Customer_Pitch` flex template and its input names live in the org, not in this repo. The controller reads two Products and two Soft Drinks by index, so it throws if fewer than two of either have the chosen `Rating__c`.
- **Account list UI**: LWC `accountList` ("My Accounts" cards) calls `AccountListController.getAccounts(displayCount)`, which is cacheable and uses `WITH USER_MODE`. It returns the top 2–5 Accounts by AnnualRevenue plus a `COUNT()` of all Accounts, so it never queries every row. The App Builder property `displayCount` (2–5, default 2) sets how many cards show. `AccountListController.searchAccountsByName(searchTerm)` returns up to 50 Accounts whose Name contains the term, treating `%` and `_` literally. No LWC calls it yet.
- **External integrations**: `TicketSystem` posts to the named credential `callout:freshDesk`, which must exist in the org. It returns `''` on any failure instead of throwing, so `CaseCopilot` still inserts the Case with a blank `freshDeskId__c`. `CaseCopilot` always sends FreshDesk priority 1 and status 2, whatever Priority the user gave. The JSON body is concatenated without escaping, so quotes or newlines in Subject or Description make it invalid. `ZipCodeName` calls api.zipcodestack.com with a placeholder `apikey` header (`YOUR_API_KEY`). It uses the URL directly, so the org needs a Remote Site Setting, which is not in this repo.
- **Batch Apex**: `ReopenHighPriorityCasesBatch` reopens Cases where `Priority = 'High' AND Status = 'Closed'`. It is not an agent action. Run it with `Database.executeBatch(new ReopenHighPriorityCasesBatch(), 200);`, or pass a status such as `'Working'` to the constructor. With no status given, it uses a Case status named `Open` if the org has one, otherwise the org's default open status (usually `New`), because a standard org has no `Open` status. It saves with `Database.update(scope, false)`, so failed records are only counted and logged in `finish`. It is deployed to `agentOrg` but has not been run against real data.
- **Data model**: custom objects `Soft_Drink__c` and `Soft_Drink_Order__c`. `Soft_Drink_Order__c.Soft_Drink__c` is a master-detail field (not reparentable), `Account__c` is an optional Lookup, and there is an `Order_Number__c` field. `Soft_Drink__c.Quantity_Used__c` is a roll-up SUM of all its orders' `Quantity__c`, and `Quantity_Left__c` is the formula `Total_Quantity__c - Quantity_Used__c`. Both objects have Lightning record pages (`Soft_Drink_Record_Page`, `Soft_Drink_Order_Record_Page`) that their object metadata sets as the View override, so deploy the pages with the objects or the deploy fails. There are also demo custom fields on Account, Case, Contact, Lead, Opportunity, Order and Product2. Flows (`Create_a_Task_Flow`, `Initiate_Return`, `Update_Soft_Drink_Flow`) are also used as agent actions. `Beer__c` is an object-metadata-only custom object (AutoNumber name, no fields), and nothing else in the repo refers to it.
- **Apex trigger**: `AccountTrigger` (before and after insert and update) passes everything to `AccountTriggerHandler`, one method per context. Each handler method is still an empty `TODO` stub, so the trigger does nothing yet. Put new Account trigger logic in the handler and keep it bulk-safe. Their metadata uses API version 65.0.
- **Record-triggered flow**: `Soft_Drink_Order_Follow_Up_Task` runs after a `Soft_Drink_Order__c` is created with `Status__c = 'Open'`. It runs on create only, so an order changed to Open later gets no Task. A Decision (`Has_Account`) checks that `Account__c` is set. If it is, the flow creates a Task with `WhatId` set to the order's Account, Subject "Follow up on Soft Drink Order", and a due date of `TODAY() + 3`. If not, it creates nothing. Orders created by the `SoftDrinkOrderController` agent action never get a Task, because that action does not set `Account__c`. Task Status and Priority use the org defaults. It is deployed and active in `agentOrg`. It was tested with a throwaway Apex test class in a validate-only deploy, and that test class is not in the repo.
- **Validation rule**: `Soft_Drink_Order__c.Soft_Drink_Available` only runs on update (`NOT(ISNEW())`), so new orders are never checked. It blocks the save if the Soft Drink's `Status__c` is `Expired`, or if `Quantity__c > Quantity_Left__c + PRIORVALUE(Quantity__c)`. The prior quantity is added back because `Quantity_Used__c` already includes this order, and without it every edit would count the order twice. One side effect is that orders on an expired Soft Drink can't be edited at all, including to cancel them. `Update_Soft_Drink_Flow` sets the Soft Drink to `Expired` before it cancels that drink's Open orders, so the cancel step should be blocked by this rule (found by reading the metadata, not tested). The rule's description must be 255 characters or fewer. It is deployed to `agentOrg` and was tested the same throwaway way as the flow.
- **Access**: the `Soft_Drink_Access` permission set grants CRUD (no View All or Modify All) on both objects, makes both tabs visible, and grants field access. Calculated fields are read-only, and the master-detail field can't be listed. Add every new field on these objects to it, or users won't see the field. It is assigned to the `agentOrg` user. Other users need `sf org assign permset -n Soft_Drink_Access -b <username>`. The tabs are in no Lightning app, so they only appear in the App Launcher. Neither `Soft_Drink_Access` nor the `Admin` profile file grants `AccountListController`. Non-admin users of `accountList` need Apex class access to it.

### Gotchas

- `UserInfoHandler.cls` has no `.cls-meta.xml`, so deploying it fails until you add one.
- `.forceignore` excludes `package.xml`, `**/__tests__/**`, `jsconfig.json` and `.eslintrc.json`, so those are never deployed.
- Anonymous Apex (`sf apex run`) won't compile against fields the running user has no field access to ("Field does not exist"). To test without granting access or leaving data behind, put the test in a temporary test class and run `sf project deploy validate -l RunSpecifiedTests -t <Class>`, which runs the tests but saves nothing to the org.
- Case Status values are `Closed` (not "Close"). The standard open values are `New`, `Working` and `Escalated`.
