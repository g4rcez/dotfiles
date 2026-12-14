import type { Register } from 'claude-code'

const MODELS = ['haiku', 'sonnet', 'opus', 'fable'] as const

export const register: Register = on => {
  on('session.start', async ($, e, next) => {
    await $.command.register({
      name: 'cycle-model',
      description: `Switch to the next model: ${MODELS.join(', ')}`,
      immediate: true,
    })

    return next(e)
  })

  on('command.run', { command: 'cycle-model' }, async $ => {
    const current = await $.session.model()
    const index = MODELS.findIndex(alias => current.includes(alias))
    const model = MODELS[(index + 1) % MODELS.length]!
    const { deny } = await $.config.set({ key: 'model', value: model })

    return { text: deny ?? `Model: ${model}` }
  })
}
