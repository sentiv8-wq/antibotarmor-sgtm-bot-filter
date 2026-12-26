___TERMS_OF_SERVICE___

By creating or modifying this file you agree to Google Tag Manager's Community
Template Gallery Developer Terms of Service available at
https://developers.google.com/tag-manager/gallery-tos (or such other URL as
Google may provide), as modified from time to time.


___INFO___

{
  "type": "MACRO",
  "id": "cvt_temp_public_id",
  "version": 1,
  "securityGroups": [],
  "displayName": "Antibot Armor Pro — sGTM Bot Filter & Webhook Safe-Pass",
  "categories": [
    "ANALYTICS",
    "UTILITY"
  ],
  "description": "Server-Side GTM variable evaluating Antibot Armor Pro edge headers, headless automation User-Agents, Meta CAPI event_id dedup, and CRM/Shopify webhook safe-pass.",
  "containerContexts": [
    "SERVER"
  ]
}


___TEMPLATE_PARAMETERS___

[
  {
    "type": "SELECT",
    "name": "outputType",
    "displayName": "sGTM Variable Output",
    "macrosInSelect": false,
    "selectItems": [
      {
        "value": "is_bot_boolean",
        "displayValue": "Is Bot? Boolean (true = block CAPI/GA4 tag, false = allow)"
      },
      {
        "value": "traffic_verdict",
        "displayValue": "Verdict String (allow_human / block_bot / quarantine / webhook_bypass)"
      },
      {
        "value": "capi_event_id",
        "displayValue": "Edge Event ID (X-Antibot-Armor-Event-Id or event_id fallback)"
      }
    ],
    "simpleValueType": true,
    "defaultValue": "is_bot_boolean",
    "help": "Attach as a Blocking Trigger (Is Bot equals true) on Google Ads, GA4, Meta CAPI, and TikTok sGTM tags to prevent synthetic conversion poisoning."
  },
  {
    "type": "TEXT",
    "name": "verdictHeaderName",
    "displayName": "Edge Verdict HTTP Header",
    "simpleValueType": true,
    "defaultValue": "x-antibot-armor-verdict",
    "help": "Header injected by your self-hosted Antibot Armor Pro Nginx/Linux edge reverse proxy."
  },
  {
    "type": "TEXT",
    "name": "scoreHeaderName",
    "displayName": "Edge Bot Risk Score Header (0-100)",
    "simpleValueType": true,
    "defaultValue": "x-antibot-armor-score"
  },
  {
    "type": "TEXT",
    "name": "scoreThreshold",
    "displayName": "Block Risk Score Threshold",
    "simpleValueType": true,
    "defaultValue": "70",
    "help": "Requests with numeric edge risk score >= threshold are classified as non-human."
  },
  {
    "type": "CHECKBOX",
    "name": "enableWebhookSafePass",
    "checkboxText": "Enable CRM & Checkout Webhook Safe-Pass (Shopify, HubSpot, Stripe, GoHighLevel)",
    "simpleValueType": true,
    "defaultValue": true,
    "help": "Prevents server-to-server O2O conversion webhooks from being falsely blocked as headless HTTP scripts (a common issue in generic sGTM bot detectors)."
  },
  {
    "type": "CHECKBOX",
    "name": "enableUaFallback",
    "checkboxText": "Enable Built-In Headless & Scraper User-Agent Fallback",
    "simpleValueType": true,
    "defaultValue": true,
    "help": "Also checks x-device-bot and User-Agent signatures (HeadlessChrome, Playwright, Puppeteer, Selenium, curl, python-requests) when edge headers are absent."
  },
  {
    "type": "CHECKBOX",
    "name": "debugLogging",
    "checkboxText": "Log sGTM Bot Filter Verdict in Preview Console",
    "simpleValueType": true,
    "defaultValue": false
  }
]


___SANDBOXED_JS_FOR_SERVER___

const getRequestHeader = require('getRequestHeader');
const getEventData = require('getEventData');
const makeInteger = require('makeInteger');
const makeString = require('makeString');
const logToConsole = require('logToConsole');

const outputType = data.outputType || 'is_bot_boolean';
const verdictHeader = (data.verdictHeaderName || 'x-antibot-armor-verdict').toLowerCase();
const scoreHeader = (data.scoreHeaderName || 'x-antibot-armor-score').toLowerCase();
const threshold = makeInteger(data.scoreThreshold || 70);

// 1. Meta CAPI / Google Ads Deduplication Event ID Extraction
if (outputType === 'capi_event_id') {
  const headerEid = getRequestHeader('x-antibot-armor-event-id');
  if (headerEid) {
    return makeString(headerEid);
  }
  const evEid = getEventData('event_id') || getEventData('x-fb-ck-event-id');
  return evEid ? makeString(evEid) : '';
}

// 2. CRM & E-Commerce Server-to-Server Webhook Safe-Pass
// Ensures legitimate Shopify, Stripe, HubSpot, and GoHighLevel O2O webhooks are not dropped as bots
if (data.enableWebhookSafePass !== false) {
  const hasWebhookSig = (
    !!getRequestHeader('x-shopify-hmac-sha256') ||
    !!getRequestHeader('x-shopify-topic') ||
    !!getRequestHeader('x-hubspot-signature') ||
    !!getRequestHeader('x-hubspot-signature-v3') ||
    !!getRequestHeader('stripe-signature') ||
    !!getRequestHeader('x-ghl-signature') ||
    !!getRequestHeader('x-armor-webhook-verified')
  );
  if (hasWebhookSig) {
    if (data.debugLogging) {
      logToConsole('[Antibot Armor sGTM] Authenticated CRM/Checkout webhook detected -> webhook_bypass');
    }
    return outputType === 'is_bot_boolean' ? false : 'webhook_bypass';
  }
}

// 3. Evaluate Self-Hosted Antibot Armor Pro Edge Headers
const rawVerdict = getRequestHeader(verdictHeader);
const verdict = rawVerdict ? makeString(rawVerdict).toLowerCase().trim() : '';

if (verdict === 'bot' || verdict === 'block' || verdict === 'blocked' || verdict === 'deny') {
  return outputType === 'is_bot_boolean' ? true : 'block_bot';
}
if (verdict === 'quarantine' || verdict === 'challenge' || verdict === 'suspect') {
  return outputType === 'is_bot_boolean' ? true : 'quarantine';
}
if (verdict === 'human' || verdict === 'verified' || verdict === 'allow' || verdict === 'pass') {
  return outputType === 'is_bot_boolean' ? false : 'allow_human';
}

const rawScore = getRequestHeader(scoreHeader) || getRequestHeader('x-adsec-bot-score');
if (rawScore !== undefined && rawScore !== null && rawScore !== '') {
  const numericScore = makeInteger(rawScore);
  if (numericScore >= threshold) {
    if (data.debugLogging) {
      logToConsole('[Antibot Armor sGTM] Edge risk score ' + numericScore + ' >= ' + threshold + ' -> block_bot');
    }
    return outputType === 'is_bot_boolean' ? true : 'block_bot';
  }
}

// 4. Optional Fallback Compatibility (x-device-bot + Headless/Automation User-Agent Signatures)
if (data.enableUaFallback !== false) {
  const xDeviceBot = getRequestHeader('x-device-bot');
  if (xDeviceBot && makeString(xDeviceBot).toLowerCase() === 'true') {
    return outputType === 'is_bot_boolean' ? true : 'block_bot';
  }

  const rawUa = getRequestHeader('user-agent') || getEventData('user_agent') || '';
  const ua = makeString(rawUa).toLowerCase();
  const botTokens = [
    'headlesschrome',
    'phantomjs',
    'playwright',
    'puppeteer',
    'selenium',
    'webdriver',
    'cypress',
    'python-requests',
    'python-httpx',
    'aiohttp',
    'go-http-client',
    'curl/',
    'wget/',
    'scrapy',
    'ahrefsbot',
    'semrushbot',
    'mj12bot',
    'dotbot',
    'bytespider',
    'petalbot'
  ];

  for (let i = 0; i < botTokens.length; i++) {
    if (ua.indexOf(botTokens[i]) !== -1) {
      if (data.debugLogging) {
        logToConsole('[Antibot Armor sGTM] Matched automation UA token: ' + botTokens[i]);
      }
      return outputType === 'is_bot_boolean' ? true : 'block_bot';
    }
  }
}

return outputType === 'is_bot_boolean' ? false : 'allow_human';


___SERVER_PERMISSIONS___

[
  {
    "instance": {
      "key": {
        "publicId": "read_request",
        "versionId": "1"
      },
      "param": [
        {
          "key": "headerWhitelist",
          "value": {
            "type": 2,
            "listItem": [
              {
                "type": 3,
                "mapKey": [
                  {
                    "type": 1,
                    "string": "headerName"
                  }
                ],
                "mapValue": [
                  {
                    "type": 1,
                    "string": "x-antibot-armor-verdict"
                  }
                ]
              },
              {
                "type": 3,
                "mapKey": [
                  {
                    "type": 1,
                    "string": "headerName"
                  }
                ],
                "mapValue": [
                  {
                    "type": 1,
                    "string": "x-antibot-armor-score"
                  }
                ]
              },
              {
                "type": 3,
                "mapKey": [
                  {
                    "type": 1,
                    "string": "headerName"
                  }
                ],
                "mapValue": [
                  {
                    "type": 1,
                    "string": "x-adsec-bot-score"
                  }
                ]
              },
              {
                "type": 3,
                "mapKey": [
                  {
                    "type": 1,
                    "string": "headerName"
                  }
                ],
                "mapValue": [
                  {
                    "type": 1,
                    "string": "x-antibot-armor-event-id"
                  }
                ]
              },
              {
                "type": 3,
                "mapKey": [
                  {
                    "type": 1,
                    "string": "headerName"
                  }
                ],
                "mapValue": [
                  {
                    "type": 1,
                    "string": "x-armor-webhook-verified"
                  }
                ]
              },
              {
                "type": 3,
                "mapKey": [
                  {
                    "type": 1,
                    "string": "headerName"
                  }
                ],
                "mapValue": [
                  {
                    "type": 1,
                    "string": "x-shopify-hmac-sha256"
                  }
                ]
              },
              {
                "type": 3,
                "mapKey": [
                  {
                    "type": 1,
                    "string": "headerName"
                  }
                ],
                "mapValue": [
                  {
                    "type": 1,
                    "string": "x-shopify-topic"
                  }
                ]
              },
              {
                "type": 3,
                "mapKey": [
                  {
                    "type": 1,
                    "string": "headerName"
                  }
                ],
                "mapValue": [
                  {
                    "type": 1,
                    "string": "x-hubspot-signature"
                  }
                ]
              },
              {
                "type": 3,
                "mapKey": [
                  {
                    "type": 1,
                    "string": "headerName"
                  }
                ],
                "mapValue": [
                  {
                    "type": 1,
                    "string": "x-hubspot-signature-v3"
                  }
                ]
              },
              {
                "type": 3,
                "mapKey": [
                  {
                    "type": 1,
                    "string": "headerName"
                  }
                ],
                "mapValue": [
                  {
                    "type": 1,
                    "string": "stripe-signature"
                  }
                ]
              },
              {
                "type": 3,
                "mapKey": [
                  {
                    "type": 1,
                    "string": "headerName"
                  }
                ],
                "mapValue": [
                  {
                    "type": 1,
                    "string": "x-ghl-signature"
                  }
                ]
              },
              {
                "type": 3,
                "mapKey": [
                  {
                    "type": 1,
                    "string": "headerName"
                  }
                ],
                "mapValue": [
                  {
                    "type": 1,
                    "string": "x-device-bot"
                  }
                ]
              },
              {
                "type": 3,
                "mapKey": [
                  {
                    "type": 1,
                    "string": "headerName"
                  }
                ],
                "mapValue": [
                  {
                    "type": 1,
                    "string": "user-agent"
                  }
                ]
              }
            ]
          }
        },
        {
          "key": "headersAllowed",
          "value": {
            "type": 8,
            "boolean": true
          }
        },
        {
          "key": "requestAccess",
          "value": {
            "type": 1,
            "string": "specific"
          }
        },
        {
          "key": "headerAccess",
          "value": {
            "type": 1,
            "string": "specific"
          }
        },
        {
          "key": "queryParameterAccess",
          "value": {
            "type": 1,
            "string": "none"
          }
        }
      ]
    },
    "clientAnnotations": {
      "isEditedByUser": true
    },
    "isRequired": true
  },
  {
    "instance": {
      "key": {
        "publicId": "read_event_data",
        "versionId": "1"
      },
      "param": [
        {
          "key": "keyPatterns",
          "value": {
            "type": 2,
            "listItem": [
              {
                "type": 1,
                "string": "event_id"
              },
              {
                "type": 1,
                "string": "x-fb-ck-event-id"
              },
              {
                "type": 1,
                "string": "user_agent"
              }
            ]
          }
        },
        {
          "key": "eventDataAccess",
          "value": {
            "type": 1,
            "string": "specific"
          }
        }
      ]
    },
    "clientAnnotations": {
      "isEditedByUser": true
    },
    "isRequired": true
  },
  {
    "instance": {
      "key": {
        "publicId": "logging",
        "versionId": "1"
      },
      "param": [
        {
          "key": "environments",
          "value": {
            "type": 1,
            "string": "debug"
          }
        }
      ]
    },
    "isRequired": true
  }
]


___TESTS___

scenarios:
- name: Flags bot when edge verdict header equals bot
  code: |-
    const mockData = {
      outputType: 'is_bot_boolean',
      verdictHeaderName: 'x-antibot-armor-verdict',
      enableWebhookSafePass: true,
      enableUaFallback: true
    };
    mock('getRequestHeader', function(h) {
      if (h === 'x-antibot-armor-verdict') return 'bot';
      return undefined;
    });
    mock('getEventData', function() { return undefined; });
    let res = runCode(mockData);
    assertThat(res).isEqualTo(true);
- name: Preserves Shopify O2O webhook via Safe-Pass even with script User-Agent
  code: |-
    const mockData = {
      outputType: 'traffic_verdict',
      enableWebhookSafePass: true,
      enableUaFallback: true
    };
    mock('getRequestHeader', function(h) {
      if (h === 'x-shopify-hmac-sha256') return 'sha256_valid_token';
      if (h === 'user-agent') return 'Ruby/Shopify-Webhook';
      return undefined;
    });
    mock('getEventData', function() { return undefined; });
    let res = runCode(mockData);
    assertThat(res).isEqualTo('webhook_bypass');
- name: Catches HeadlessChrome User-Agent when edge headers are absent
  code: |-
    const mockData = {
      outputType: 'is_bot_boolean',
      enableWebhookSafePass: true,
      enableUaFallback: true
    };
    mock('getRequestHeader', function(h) {
      if (h === 'user-agent') return 'Mozilla/5.0 (X11; Linux x86_64) HeadlessChrome/129.0.0.0';
      return undefined;
    });
    mock('getEventData', function() { return undefined; });
    let res = runCode(mockData);
    assertThat(res).isEqualTo(true);


___NOTES___

Antibot Armor Pro Global (https://antibotarmor.com)
Apache 2.0 Open-Source Server-Side GTM (sGTM) Bot Filter, Meta CAPI Event-ID Deduplicator & Webhook Safe-Pass.
