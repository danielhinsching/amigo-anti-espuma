# Amigo Secreto · Anti-Espuma Awards

Site do amigo secreto da Liga Ágora no Anti-Espuma Awards, com bilhete dourado e espuma.
É HTML puro, com o banco no Supabase e o deploy no Vercel.

## Páginas

- `/?c=CODIGO`: o link de cada participante. A pessoa entra, toca no envelope dourado e o bilhete revela quem ela tirou.
- `/admin`: o painel. Nele dá para cadastrar os nomes, copiar o link de cada pessoa, fazer o sorteio e ver quem já abriu o bilhete.

## Como funciona

- O sorteio embaralha todo mundo e forma um ciclo único, então ninguém tira a si mesmo.
- As tabelas ficam fechadas (RLS ligado e sem políticas). O site só usa as funções RPC de `supabase/schema.sql`.
  - O participante só consegue ver o próprio par, com o código do próprio link.
  - O painel exige a senha de admin, que fica guardada com bcrypt.
- O painel não mostra os pares, para o segredo valer também para o admin.
- Se você remover alguém depois do sorteio, o sorteio é desfeito e precisa ser feito de novo.
- Se você adicionar alguém depois do sorteio, também precisa refazer o sorteio.

## Deploy

1. No Vercel, importe este repositório. Não precisa configurar build: é um site estático.
2. O `config.js` já aponta para o projeto `amigo-anti-espuma` no Supabase, usando a chave publicável.
3. Abra `/admin`, entre com a senha, cole os nomes (um por linha) e clique em **Copiar todos os links**.
