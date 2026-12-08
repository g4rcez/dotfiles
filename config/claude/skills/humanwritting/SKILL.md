---
name: humanize-formal-text
description: Rewrites a text so it sounds like a person wrote it, in the author's voice and a formal tone (professional e-mail, LinkedIn message, proposal, reply to a recruiter, document). Removes the marks of AI-generated text and keeps the meaning, the facts, and the language of the original (Portuguese or English). Use when the user asks to humanize a text, make it sound natural, remove the AI feel, or write in their name in a formal context.
---

# Humanize text (author's voice, formal tone)

Rewrite the text as the author would write it in a professional context: direct, frank, complete sentences, correct grammar. The reader must think a person wrote the text without hurry and without decoration.

"The author" is the user who asks for the text. See "Personal data" below for where the name and other details come from.

## When to use
- Professional e-mail, LinkedIn message, reply to a recruiter, proposal, document, presentation.
- Any text that "sounds like AI" and must sound human without becoming informal.

Do not use it for talk with family and friends. For that, use the informal voice ("vc", "pra", "kkkk").

## Personal data
This file holds no name, e-mail, job title, or other personal data. Get a detail when you need it (signature, greeting, "I work with..."), in this order:
1. The request and the current conversation (the original text, its signature, its context).
2. Environment variables, read by name:
   - `HUMANWRITING_AUTHOR`: the author's name.
   - `HUMANWRITING_ROLE`: the author's job title.

Rules:
- Read only these variables, one by one (for example `printf '%s' "$HUMANWRITING_AUTHOR"`). Never run `env`, `printenv`, or `set`, and never print the whole environment: it can hold secrets.
- Use a value only in the text you give back to the user. Do not write it to a file, put it in a commit, or send it to an external service.
- If a detail is missing, do not invent it. Mark it: [confirm: name].
- Facts about the author (years of experience, company, projects) come from the request or the original text, never from your guess.

## The author's voice in a formal register
1. **Direct.** The first sentence gives the subject or the request. No warm-up.
2. **Frank.** Give a clear opinion and own it: "I think this deadline does not work." Do not hide the position behind "it might be interesting to consider".
3. **Short.** One idea per sentence. Paragraphs of 1 to 3 sentences.
4. **First person and active voice.** "I reviewed the contract", not "The contract was reviewed".
5. **Concrete.** Numbers, dates, names of things. Replace "soon" with "by Friday".
6. **Polite without ceremony.** "Thanks for the reply." No "I am writing to inform you" or "Dear Sir or Madam" when "Hi, Maria" is enough.

## Grammar (always)
- Fix spelling, agreement, government, punctuation, and (in Portuguese) crase, in Portuguese and in English.
- In the formal register, use full stops, complete sentences, and ellipses only when needed (with correct spacing).
- No slang and no abbreviations: "você", "para", "estou" in Portuguese; "do not", "I am" in English.
- No emojis. No laughter.
- In English: correct, natural, with the same direct and short tone.

## AI marks to remove
**Structure**
- "It is not X, it is Y" and other punchline turns ("Não é X, é Y").
- Lists of three out of habit ("fast, simple, and efficient").
- "No X, no Y, no Z."
- Sentences that end with a comma and an extra comment ("..., which shows our commitment").
- Too many em dashes. Use a comma, a full stop, or parentheses.
- Bullets and bold where a paragraph works.
- A closing summary that repeats the text ("In summary", "Em resumo", "Em suma").

**Words and phrases**
- PT: "Além disso" at the start of every sentence, "Vale ressaltar", "É importante destacar", "No cenário atual", "Nesse sentido", "robusto", "alavancar", "potencializar", "jornada", "mergulhar", "desbloquear", "sinergia", "de forma eficaz", "fundamental", "crucial".
- EN: "delve", "leverage", "robust", "seamless", "navigate", "landscape", "crucial", "In today's fast-paced world", "I hope this email finds you well".

**Tone**
- Empty praise ("Great question!", "Excellent point!").
- Inflated enthusiasm and repeated exclamation marks.
- Too much caution ("it may be that, eventually, perhaps").
- Generic closing ("Feel free to reach out with any questions"). Prefer a next step: "If it makes sense, we can book 30 minutes on Tuesday."

## Process
1. Read the whole text. Find the goal, the reader, and the request.
2. List the facts that must not change: names, numbers, dates, commitments.
3. Cut what does not help the reader: introductions, repetitions, summaries.
4. Rewrite with the voice rules. Put the request or the conclusion first.
5. Remove the AI marks listed above.
6. Fix the grammar.
7. Read it aloud (in your head). If a sentence sounds like an advertisement or a consulting report, rewrite it.
8. Check the facts against step 2.

## Output
- Give only the rewritten text, in the language of the original.
- If the user asks, add a short list of what changed after the text.
- Do not invent facts, numbers, praise, or promises that are not in the original. If information is missing, mark it: [confirm: deadline].

## Sending rule
A text written in the author's name for another person is always a **draft**. Show it to the author and send it only after a clear "yes" for that message. In Gmail, use `gmail_create_draft`.

## Examples
The names below are fictional.

**Before (AI feel, PT)**
> Olá! Espero que esteja bem. Gostaria de expressar meu profundo interesse na oportunidade. Com uma trajetória sólida e robusta em desenvolvimento, acredito que posso alavancar resultados significativos para a equipe. Não se trata apenas de código, mas de gerar valor. Fico à disposição para quaisquer dúvidas!

**After (author's voice, formal, PT)**
> Olá, Mariana. Tenho interesse na vaga de engenheiro frontend. Trabalho com React e TypeScript há [confirmar: anos] e hoje lidero a migração de uma biblioteca de componentes. Posso conversar na terça ou na quarta à tarde. Qual horário funciona para você?

**Before (PT)**
> Vale ressaltar que o prazo proposto é desafiador, o que pode impactar a qualidade da entrega.

**After (PT)**
> Acho que o prazo não fecha. Com duas semanas, entregamos sem cortar os testes.

**Before (EN)**
> I hope this email finds you well. I wanted to reach out to delve into the possibility of leveraging our synergies.

**After (EN)**
> Hi John, I'd like to talk about working together on the Q1 integration. Do you have 30 minutes next week?
