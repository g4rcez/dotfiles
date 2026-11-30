import { readFile, rename, writeFile } from 'node:fs/promises'
import { homedir } from 'node:os'
import { join, resolve, sep } from 'node:path'
import { findConfigFile, loadConfig } from '../../core/config/loader.ts'
import { createSymlink } from '../../core/symlink/manager.ts'
import { expandPath } from '../../core/symlink/resolver.ts'
import { ensureParentDir, getPathType } from '../../utils/fs.ts'
import { logger } from '../../utils/logger.ts'

export interface ConfigCommandOptions {
  config?: string
  dryRun?: boolean
}

// shortcut: text insert into the first `symlinks: {` line, not an AST edit; upgrade if a
// profile declares `symlinks` before the base one or the config stops using object literals
function addSymlinkEntry(content: string, key: string, value: string): string {
  const entry = `${JSON.stringify(key)}: ${JSON.stringify(value)},`
  const block = /^([ \t]*)symlinks[ \t]*:[ \t]*\{[ \t]*\r?\n([ \t]*)/m
  if (!block.test(content)) {
    throw new Error(`No "symlinks: {" block found. Nothing changed. Add this line by hand: ${entry}`)
  }
  return content.replace(block, (match, outer: string, inner: string) => {
    const indent = inner.length > outer.length ? inner : `${outer}  `
    return `${match.slice(0, match.length - inner.length)}${indent}${entry}\n${inner}`
  })
}

export async function configCommand(name: string, options: ConfigCommandOptions = {}) {
  if (!name || name === '.' || name === '..' || name.includes('/')) {
    throw new Error(`Invalid name "${name}": use a folder name from ~/.config`)
  }

  const configFile = findConfigFile(options.config)
  const { raw, configDir } = await loadConfig({ configPath: options.config })
  if (!configFile || !raw.config) {
    throw new Error('Set the "config" property (folder for adopted configs) in your config file')
  }

  const home = homedir()
  const target = join(home, '.config', name)
  const source = join(resolve(configDir, expandPath(raw.config, home)), name)

  const type = getPathType(target)
  if (type !== 'directory') {
    throw new Error(`${target} must be a real directory, found: ${type}`)
  }
  if (getPathType(source) !== 'none') {
    throw new Error(`${source} already exists. Nothing changed`)
  }

  const key = `~/.config/${name}`
  const value = source.startsWith(home + sep) ? `~${source.slice(home.length)}` : source
  const content = await readFile(configFile, 'utf8')
  const declared = content.includes(`"${key}"`) || content.includes(`'${key}'`)
  const updated = declared ? content : addSymlinkEntry(content, key, value)
  if (declared) {
    logger.warn(`"${key}" is already in ${configFile}. Check that it points to ${value}`)
  }

  if (options.dryRun) {
    logger.info(`[DRY RUN] Would move ${target} -> ${source}`)
    if (!declared) logger.info(`[DRY RUN] Would add "${key}": "${value}" to ${configFile}`)
    logger.info(`[DRY RUN] Would create symlink: ${target} -> ${source}`)
    return
  }

  await ensureParentDir(source)
  await rename(target, source)
  if (!declared) await writeFile(configFile, updated)

  const linked = await createSymlink({
    source,
    target,
    backup: true,
    force: false,
    createDirs: true,
  })
  if (!linked) {
    throw new Error(`Symlink failed. Your files are in ${source}. Run "dots apply" to retry`)
  }
}
