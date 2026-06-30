#!/usr/bin/env node
// claude-pr-deep-review installer
// Usage: npx claude-pr-deep-review

const fs = require('fs');
const path = require('path');

const HOME = process.env.HOME || process.env.USERPROFILE;
const CLAUDE_DIR = path.join(HOME, '.claude');
const SKILLS_DIR = path.join(CLAUDE_DIR, 'skills', 'pr-deep-review');
const COMMANDS_DIR = path.join(CLAUDE_DIR, 'commands');
const PKG_ROOT = path.resolve(__dirname, '..');

function mkdirp(dir) {
  fs.mkdirSync(dir, { recursive: true });
}

console.log('');
console.log('Installing claude-pr-deep-review...');
console.log('');

// Install skill
mkdirp(SKILLS_DIR);
fs.copyFileSync(
  path.join(PKG_ROOT, 'skills', 'pr-deep-review', 'SKILL.md'),
  path.join(SKILLS_DIR, 'SKILL.md')
);
console.log('[1/2] Skill installed (/pr-deep-review)');

// Install command
mkdirp(COMMANDS_DIR);
fs.copyFileSync(
  path.join(PKG_ROOT, 'commands', 'pr-deep-review.md'),
  path.join(COMMANDS_DIR, 'pr-deep-review.md')
);
console.log('[2/2] Command installed (/pr-deep-review)');

console.log('');
console.log('=== claude-pr-deep-review installed ===');
console.log('');
console.log('Usage: invoke /pr-deep-review in any Claude Code session.');
console.log('Pass: branch name, base branch (optional), task details, reference doc path.');
console.log('');
