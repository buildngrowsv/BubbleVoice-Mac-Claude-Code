# LLM Models and Structured Output Reference

**Last Updated:** January 18, 2026

This document provides the latest information on LLM models, structured output capabilities, and API details for OpenAI, Anthropic, and Google Gemini.

---

## OpenAI Models (January 2026)

### Latest Models

| Model | Released | Status | Use Case |
|-------|----------|--------|----------|
| **GPT-5.2** | Dec 11, 2025 | ✅ Current Flagship | Best overall - instant & thinking modes |
| **GPT-5.1** | Nov 2025 | ✅ Recommended | Faster, personality options, coding |
| **GPT-5** | Aug 2025 | ✅ Available | Solid general purpose |
| **GPT-4.1** | April 2025 | ✅ Available | Long context, efficient |
| **GPT-4o** | May 2024 | ⚠️ **DEPRECATED FEB 16, 2026** | Multimodal - migrate away |
| **o3, o4-mini** | 2025 | ✅ Available | Reasoning, vision support |

### ⚠️ Important Deprecations

- **GPT-4o API access ends February 16, 2026**
- Migrate to GPT-5.1 or GPT-5.2
- Legacy GPT-4 snapshots deprecated March 26, 2026

### Structured Output Support

**Method 1: Function Calling with `strict: true`**
- Supported on: All function-calling models (GPT-4-0613+, GPT-3.5-turbo-0613+)
- Use `tools` parameter with `strict: true` in function definition

**Method 2: `response_format` with `json_schema`**
- Supported on: GPT-4o-2024-08-06, GPT-4o-mini-2024-07-18, GPT-5.x series
- Direct structured output without function calling

**Example Request:**

```json
{
  "model": "gpt-5.2",
  "messages": [
    {"role": "system", "content": "You are a helpful assistant."},
    {"role": "user", "content": "Generate 3 project ideas"}
  ],
  "response_format": {
    "type": "json_schema",
    "json_schema": {
      "name": "project_ideas",
      "strict": true,
      "schema": {
        "type": "object",
        "properties": {
          "ideas": {
            "type": "array",
            "items": {
              "type": "object",
              "properties": {
                "title": {"type": "string"},
                "description": {"type": "string"}
              },
              "required": ["title", "description"],
              "additionalProperties": false
            }
          }
        },
        "required": ["ideas"],
        "additionalProperties": false
      }
    }
  }
}
```

**Limitations:**
- First request with new schema has higher latency (preprocessing)
- Partial JSON Schema support (not all features)
- Can return `"refusal"` for unsafe requests
- If `max_tokens` reached, schema may not be fully satisfied
- Parallel tool calls not compatible with strict schemas

---

## Anthropic Claude Models (January 2026)

### Latest Models

| Model | Released | Status | Use Case |
|-------|----------|--------|----------|
| **claude-3-5-sonnet-20241022** | Oct 22, 2024 | ✅ Latest | Best balance speed/quality |
| **claude-3-5-sonnet-20240620** | June 20, 2024 | ✅ Available | Previous snapshot |
| **claude-3-opus** | March 2024 | ✅ Available | Highest quality, slower |
| **claude-3-sonnet** | March 2024 | ✅ Available | Balanced |
| **claude-3-haiku** | March 2024 | ✅ Available | Fastest, cheapest |

### Structured Output Support

**Method: Tool Use (Function Calling)**
- All Claude 3+ models support tool use
- Define tools with JSON schemas
- Claude will call tools with structured JSON

**Example Request:**

```json
{
  "model": "claude-3-5-sonnet-20241022",
  "max_tokens": 1024,
  "tools": [
    {
      "name": "get_project_ideas",
      "description": "Generate project ideas",
      "input_schema": {
        "type": "object",
        "properties": {
          "ideas": {
            "type": "array",
            "items": {
              "type": "object",
              "properties": {
                "title": {"type": "string"},
                "description": {"type": "string"}
              },
              "required": ["title", "description"]
            }
          }
        },
        "required": ["ideas"]
      }
    }
  ],
  "messages": [
    {"role": "user", "content": "Generate 3 project ideas"}
  ]
}
```

**Response Format:**
```json
{
  "content": [
    {
      "type": "tool_use",
      "id": "toolu_123",
      "name": "get_project_ideas",
      "input": {
        "ideas": [...]
      }
    }
  ]
}
```

**Key Features:**
- Excellent at following schemas
- Can use multiple tools in sequence
- Supports complex nested structures
- Good at refusing invalid requests

---

## Google Gemini Models (January 2026)

### Latest Models

| Model | Released | Status | Use Case |
|-------|----------|--------|----------|
| **gemini-2.5-flash-lite** | July 2025 | ✅ **RECOMMENDED** | Fastest, cheapest, best for voice AI |
| **gemini-2.0-flash-exp** | Dec 2024 | ✅ Experimental | Latest experimental |
| **gemini-1.5-flash** | May 2024 | ✅ Stable | Fast, efficient |
| **gemini-1.5-pro** | Feb 2024 | ✅ Stable | High quality |
| **gemini-1.0-pro** | Dec 2023 | ✅ Available | Legacy |

### Gemini 2.5 Flash-Lite Highlights

- **Speed**: 887 tokens/sec (40% faster than previous)
- **Cost**: $0.10/1M input tokens, $0.40/1M output tokens
- **Context**: 1,048,576 tokens (1M+ context window)
- **Latency**: Optimized for real-time applications
- **Multimodal**: Text, code, images, audio, video input
- **Output**: Text only
- **Knowledge**: January 2025 cutoff

### Structured Output Support

**Method: `responseSchema` parameter**
- Supported on: Gemini 1.5+ models
- Direct schema enforcement in generation config

**Example Request:**

```json
{
  "contents": [
    {
      "role": "user",
      "parts": [{"text": "Generate 3 project ideas"}]
    }
  ],
  "generationConfig": {
    "responseMimeType": "application/json",
    "responseSchema": {
      "type": "object",
      "properties": {
        "ideas": {
          "type": "array",
          "items": {
            "type": "object",
            "properties": {
              "title": {"type": "string"},
              "description": {"type": "string"}
            },
            "required": ["title", "description"]
          }
        }
      },
      "required": ["ideas"]
    }
  }
}
```

**Key Features:**
- Native JSON mode with schema
- Fast and reliable
- Good for structured data extraction
- Supports complex schemas

---

## Recommended Defaults for BubbleVoice

### Primary Models (January 2026)

```swift
// OpenAI - Use GPT-5.2 (latest flagship)
let openAIModel = "gpt-5.2"

// Anthropic - Use Claude 3.5 Sonnet (latest)
let anthropicModel = "claude-3-5-sonnet-20241022"

// Gemini - Use Gemini 2.5 Flash-Lite (RECOMMENDED for voice AI)
// Fastest (887 tokens/sec), cheapest ($0.10/$0.40 per 1M tokens)
let geminiModel = "gemini-2.5-flash-lite"
```

### Structured Output Strategy

1. **For OpenAI:**
   - Use `response_format` with `json_schema` and `strict: true`
   - Works on GPT-5.x models
   - Fallback to function calling for older models

2. **For Anthropic:**
   - Use tool_use (function calling)
   - Define tool with input_schema
   - Extract JSON from tool_use response

3. **For Gemini:**
   - Use `responseSchema` in generationConfig
   - Set `responseMimeType` to "application/json"
   - Works on Gemini 1.5+ models

---

## Implementation Notes

### API Key Security

- **NEVER** expose API keys in client code
- Store in macOS Keychain (encrypted)
- Use environment variables for server-side
- Validate keys before saving
- Allow users to delete keys

### Error Handling

- Handle rate limits (429 errors)
- Handle quota exceeded errors
- Handle invalid key errors (401)
- Provide clear user feedback
- Implement retry logic with exponential backoff

### Cost Optimization

- Use streaming for better UX
- Cache responses when possible
- Use cheaper models for simple tasks
- Monitor token usage
- Set max_tokens appropriately

---

## Migration Guide

### From GPT-4o to GPT-5.2

```swift
// Old (deprecated Feb 16, 2026)
let model = "gpt-4o"

// New (recommended)
let model = "gpt-5.2"

// Changes needed:
// - Update model name
// - Verify structured output still works
// - Test response quality
// - Update pricing calculations
```

### Structured Output Migration

```swift
// Old approach (JSON mode)
let responseFormat = ["type": "json_object"]

// New approach (strict schema)
let responseFormat = [
    "type": "json_schema",
    "json_schema": [
        "name": "response",
        "strict": true,
        "schema": [...] // Your JSON schema
    ]
]
```

---

## Testing Checklist

- [ ] Validate API keys work for all providers
- [ ] Test structured output with each provider
- [ ] Verify schema enforcement
- [ ] Test error handling (invalid keys, rate limits)
- [ ] Test with latest models
- [ ] Verify cost tracking
- [ ] Test streaming responses
- [ ] Verify Keychain storage/retrieval

---

## References

- [OpenAI Structured Outputs](https://openai.com/index/introducing-structured-outputs-in-the-api/)
- [Anthropic Tool Use](https://docs.anthropic.com/claude/docs/tool-use)
- [Gemini JSON Mode](https://ai.google.dev/gemini-api/docs/json-mode)
- [OpenAI API Key Best Practices](https://help.openai.com/en/articles/5112595-best-practices-for-api-key-safety)
