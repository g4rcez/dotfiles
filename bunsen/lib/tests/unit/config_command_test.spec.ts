import { afterEach, expect, test } from 'bun:test'
import { lstat, mkdir, mkdtemp, readFile, readlink, realpath, rm, writeFile } from 'node:fs/promises'
import { tmpdir } from 'node:os'
import { join } from 'node:path'

let home = ''
const cli = join(import.meta.dir, '../../src/cli/index.ts')

// A subprocess with its own HOME keeps the real home and state file untouched.
async function dots(...args: string[]) {
  const child = Bun.spawn([process.execPath, cli, 'config', ...args], {
    env: { ...process.env, HOME: home },
    stdout: 'pipe',
    stderr: 'pipe',
  })
  const [stdout, stderr] = await Promise.all([
    new Response(child.stdout).text(),
    new Response(child.stderr).text(),
  ])
  return { code: await child.exited, output: stdout + stderr }
}

afterEach(async () => {
  await rm(home, { recursive: true, force: true })
})

async function setup(body: string) {
  home = await realpath(await mkdtemp(join(tmpdir(), 'bunsen-config-')))
  await mkdir(join(home, '.config/fish'), { recursive: true })
  await writeFile(join(home, '.config/fish/config.fish'), 'set -x A 1')
  const config = join(home, 'dotfiles.config.ts')
  await writeFile(config, body)
  return config
}

const BODY = `export default {
    config: "~/dotfiles/config",
    symlinks: {
        "~/.zshrc": "~/dotfiles/zshrc",
    },
};
`

test('moves the folder, declares it, and links it back', async () => {
  const config = await setup(BODY)

  await dots('fish', '-c', config)

  const moved = join(home, 'dotfiles/config/fish')
  expect(await readFile(join(moved, 'config.fish'), 'utf8')).toBe('set -x A 1')
  expect(await readlink(join(home, '.config/fish'))).toBe(moved)
  expect(await readFile(config, 'utf8')).toBe(`export default {
    config: "~/dotfiles/config",
    symlinks: {
        "~/.config/fish": "~/dotfiles/config/fish",
        "~/.zshrc": "~/dotfiles/zshrc",
    },
};
`)
})

test('dry run changes nothing', async () => {
  const config = await setup(BODY)

  await dots('fish', '-c', config, '--dry-run')

  expect((await lstat(join(home, '.config/fish'))).isDirectory()).toBe(true)
  expect(await readFile(config, 'utf8')).toBe(BODY)
})

test('rejects a name that leaves ~/.config', async () => {
  const config = await setup(BODY)

  const result = await dots('../fish', '-c', config)

  expect(result.code).toBe(1)
  expect(result.output).toContain('Invalid name')
})

test('keeps the folder when the config has no symlinks block', async () => {
  const config = await setup(`export default { config: "~/dotfiles/config" };\n`)

  const result = await dots('fish', '-c', config)

  expect(result.output).toContain('Add this line by hand')
  expect((await lstat(join(home, '.config/fish'))).isDirectory()).toBe(true)
})
