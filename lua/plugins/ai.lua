-- AI
-- Chat and fill-in-the-middle completion against the local ollama server.
-- Endpoint and models come from config/localllm.lua, never from here.
-- NOTE: slow is expected: this is the no-internet fallback on a CPU-only
-- host. codecompanion was picked over agentic plugins because a 3B model
-- can hold a chat but not a tool-calling loop, and it needs no Rust build.
-- minuet is manual only: nothing fires unless a key is pressed (kept out
-- of blink's default sources, no prefetch, empty auto_trigger_ft).

--    Sections:
--      -> codecompanion.nvim  [chat + inline edits]
--      -> minuet-ai.nvim      [fill-in-the-middle]

local llm = require("config.localllm")

return {
  -- codecompanion.nvim [chat + inline edits]
  -- https://github.com/olimorris/codecompanion.nvim
  {
    "olimorris/codecompanion.nvim",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-treesitter/nvim-treesitter",
    },
    cmd = {
      "CodeCompanion",
      "CodeCompanionChat",
      "CodeCompanionActions",
      "CodeCompanionCmd",
    },
    opts = {
      adapters = {
        http = {
          ollama = function()
            return require("codecompanion.adapters").extend("ollama", {
              -- Load-bearing. The ollama adapter otherwise falls back to
              -- os.getenv("OLLAMA_HOST"), which is scheme-less ("127.0.0.1:11434")
              -- because that is the form ollama's own CLI wants -- not a valid
              -- URL. config.localllm always carries the scheme.
              env = { url = llm.url },
              schema = {
                model = { default = llm.chat_model },
                -- Matches OLLAMA_CONTEXT_LENGTH. Larger windows cost prompt-eval
                -- time on a CPU-only host, which is the slowest part here.
                num_ctx = { default = 4096 },
              },
            })
          end,
        },
      },
      -- "interactions" is the current key; "strategies" still works but is
      -- migrated onto interactions at setup, and passing both makes one clobber
      -- the other. Use one.
      interactions = {
        chat = {
          adapter = "ollama",
          opts = {
            -- The stock prompt is derived from GitHub Copilot Chat's and runs
            -- ~1700 tokens. Measured on the CPU-only host: prompt eval alone
            -- took tens of minutes at 230% CPU before a single reply token
            -- appeared, which makes chat unusable rather than merely slow. A
            -- 3B model does not follow a prompt that long anyway.
            system_prompt = function()
              return table.concat({
                "You are a coding assistant inside Neovim.",
                "Answer with code first and minimal prose.",
                "Do not restate the question or explain unless asked.",
              }, " ")
            end,
          },
        },
        inline = { adapter = "ollama" },
      },
    },
  },

  -- minuet-ai.nvim [fill-in-the-middle]
  -- https://github.com/milanglacier/minuet-ai.nvim
  {
    "milanglacier/minuet-ai.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    -- Loaded on InsertEnter so setup() has run before any trigger key exists.
    -- No request is made at load time.
    event = "InsertEnter",
    cmd = "Minuet",
    opts = {
      provider = "openai_fim_compatible",
      -- Upstream default is 3 seconds, which is hopeless here: a cold 1.9G
      -- model load plus generation on a CPU with no AVX runs far past that,
      -- and every completion would silently time out.
      request_timeout = 60,
      -- Manual-only means nothing is ever coalesced or rate-limited, so both
      -- of these only add latency to a keypress.
      throttle = 0,
      debounce = 0,
      -- Third guard on manual-only, alongside staying out of default_sources
      -- and prefetch_on_insert = false.
      blink = { enable_auto_complete = false },
      -- Two completions, short. n_completions is NOT a sampling count: the
      -- backend fires that many independent curl jobs with identical bodies
      -- (openai_base.lua, `for idx = 1, n_completions`), so it is also the
      -- server-side concurrency this asks for. At 1 there is nothing for
      -- <A-;>/<A-'> to cycle to -- advance() wraps straight back onto the only
      -- suggestion -- which reads as "the next key does nothing". At 2 cycling
      -- works, and it only stays cheap where the server has a matching
      -- OLLAMA_NUM_PARALLEL; with 1 slot ollama queues the second job behind
      -- the first and the wall time doubles. That is why the count is
      -- env-resolved rather than written here: the bigger host sets 2, the
      -- small one stays at the fallback of 1, and lua/ keeps no host
      -- conditional.
      n_completions = llm.fim_completions,
      -- 512-char window keeps prompt eval cheap. Not yet retuned for the GPU
      -- tier; see the note's benchmark before raising it.
      context_window = 512,
      provider_options = {
        openai_fim_compatible = {
          -- Ollama ignores the key but minuet requires the field to resolve.
          api_key = function() return "ollama" end,
          name = "Ollama",
          end_point = llm.fim_endpoint(),
          model = llm.fim_model,
          optional = {
            -- Generation is ~5.9 tok/s at 0.5B, so this is now the dominant
            -- cost, not prompt eval: 56 tokens is ~9.5s, 32 is ~5.4s. A FIM
            -- hole is usually a line or two, so the budget buys little.
            max_tokens = 32,
            top_p = 0.9,
          },
        },
      },
      virtualtext = {
        -- Empty list = never auto-trigger. This is the manual switch.
        auto_trigger_ft = {},
        keymap = {
          accept = "<A-A>",
          accept_line = "<A-a>",
          prev = "<A-'>",
          next = "<A-;>", -- also the invoke key when nothing is shown
          dismiss = "<A-e>",
        },
      },
    },
  },
}
