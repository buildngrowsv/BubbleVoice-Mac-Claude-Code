# Command: Review Code

## Usage
```
/run review-code $FILE_OR_DIRECTORY
```

## Template Prompt

You are reviewing code in: **$ARGUMENTS**

### Review Checklist

#### 1. Code Quality
- [ ] Follows one-function-per-class pattern
- [ ] Uses descriptive names (long, primitive, descriptive)
- [ ] Has extensive comments with WHY/BECAUSE
- [ ] No mock/fake/sample data
- [ ] No hardcoded secrets or credentials

#### 2. Swift Best Practices
- [ ] Proper error handling
- [ ] Memory management (weak/unowned where needed)
- [ ] Thread safety (main thread for UI, background for heavy work)
- [ ] Optional handling (no force unwraps unless justified)

#### 3. Architecture
- [ ] Separation of concerns
- [ ] Business logic separate from UI
- [ ] Proper dependency injection
- [ ] No circular dependencies

#### 4. Performance
- [ ] No obvious performance issues
- [ ] Proper async/await usage
- [ ] No blocking main thread

#### 5. Security
- [ ] No hardcoded credentials
- [ ] Proper input validation
- [ ] Secure data handling

### Output Format

For each issue found:
```
📍 Location: [file:line]
🔴/🟡/🟢 Severity: Critical/Warning/Suggestion
📝 Issue: [description]
💡 Recommendation: [how to fix]
```

### Summary
Provide:
1. Overall code health rating (1-10)
2. Critical issues that must be fixed
3. Suggested improvements
4. Positive observations

### Announce
```bash
timeout 30 bash -c 'say -o /tmp/soft_say.aiff "Code review complete. Found [N] critical issues and [M] suggestions" && afplay -v 0.3 /tmp/soft_say.aiff'
```
