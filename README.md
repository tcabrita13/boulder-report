# Boulder Report: pôr a app a funcionar

Esta pasta é a versão operacional do Boulder Report. É o mesmo site do protótipo, mas com contas reais e dados guardados numa base de dados (Supabase), partilhados entre todas as pessoas.

Conta com uns 20 minutos. Não precisas de instalar nada no computador.

## O que está na pasta

| Ficheiro | Para que serve |
|---|---|
| `index.html` | O site |
| `config.js` | Onde pões o endereço e a chave do teu Supabase (passo 3) |
| `supabase.js` | Biblioteca oficial do Supabase (v2.120.0, licença MIT em `supabase-LICENSE.txt`) |
| `quiz.jpg`, `parceiro.jpg`, `setting.jpg` | As tuas fotos |
| `supabase/schema.sql` | Cria as tabelas e as regras de segurança (passo 2). Não precisa de ir para o site |

## 1. Criar o projeto no Supabase

1. Entra em [supabase.com](https://supabase.com) e cria uma conta (o plano Free chega).
2. Carrega em **New project**. Dá-lhe um nome (por exemplo `boulder-report`), escolhe uma palavra-passe para a base de dados e uma região na Europa (por exemplo Frankfurt ou Irlanda).
3. Se aparecer a opção **Enable Data API**, deixa-a ligada.
4. Espera um ou dois minutos até o projeto ficar pronto.

## 2. Criar as tabelas

1. No menu da esquerda abre **SQL Editor**.
2. Carrega em **New query**, cola todo o conteúdo de `supabase/schema.sql` e carrega em **Run**.
3. Deve aparecer "Success". Podes correr outra vez sem problema se precisares.

Isto cria os perfis, reviews, updates, sessões, convites, mensagens e amizades, e as regras que decidem quem pode ler e escrever o quê. Por exemplo: as mensagens só são vistas por quem as enviou e recebeu, e uma sessão privada só por quem foi convidado.

## 3. Ligar o site ao Supabase

1. No Supabase abre **Project Settings** e depois **API Keys** (e **Data API** para o endereço).
2. Copia o **Project URL** (algo como `https://abcdefgh.supabase.co`).
3. Copia a chave pública: a **Publishable key** (`sb_publishable_...`) ou, em projetos mais antigos, a **anon public** key.
4. Abre `config.js` num editor de texto e cola os dois valores:

```js
window.BR_CONFIG = {
  url: 'https://abcdefgh.supabase.co',
  anonKey: 'sb_publishable_...'
};
```

A chave pública pode estar no site: quem protege os dados são as regras do `supabase/schema.sql`. **Nunca** ponhas a chave secreta (`service_role` ou `sb_secret_...`) neste ficheiro.

Enquanto o `config.js` estiver vazio, o site funciona como o protótipo (login a fingir, nada é guardado).

## 4. Confirmação de email

O serviço de email que vem com o Supabase só envia emails para os membros da tua equipa no Supabase, e poucos por hora. Para colegas e professores conseguirem criar conta, tens duas opções:

- **Mais simples (recomendado para o projeto):** em **Authentication > Sign In / Providers > Email**, desliga **Confirm email**. As pessoas entram logo depois de criar conta.
- **Mais completo:** liga um serviço de email próprio em **Authentication > Emails > SMTP Settings** (Resend, Brevo, etc.) e deixa a confirmação ligada.

## 5. Pôr o site online (Netlify)

1. Cria uma conta grátis em [netlify.com](https://www.netlify.com).
2. Abre [app.netlify.com/drop](https://app.netlify.com/drop) e arrasta para lá esta pasta (com o `config.js` já preenchido).
3. O Netlify dá-te um endereço, por exemplo `https://boulder-report-123.netlify.app`. Em **Site configuration > Change site name** podes mudar o nome.

Para atualizar o site mais tarde, vai a **Deploys** e arrasta a pasta outra vez.

(O Vercel ou o GitHub Pages também servem: é um site estático, sem build.)

## 6. Dizer ao Supabase qual é o endereço do site

Em **Authentication > URL Configuration**:

- **Site URL:** o endereço do Netlify (por exemplo `https://boulder-report-123.netlify.app`).
- **Redirect URLs:** adiciona o mesmo endereço.

Isto faz com que o link do email de confirmação volte para o teu site.

## 7. Experimentar

1. Abre o site e carrega em **Entrar > Criar conta**. Escolhe um nome de utilizador (letras minúsculas, números, ponto ou underscore).
2. Pesquisa um ginásio real (por exemplo "Vertigo Marvila"), deixa uma review e um update de afluência.
3. Noutra janela anónima cria uma segunda conta e testa pedidos de amizade, mensagens, sessões e convites.
4. No Supabase, em **Table Editor**, vês os dados a aparecer.

## Ginásios reais e conteúdo demo

- Os ginásios de Portugal **sem etiqueta** são reais, só com dados públicos: nome, localidade, morada e site. As fontes estão em `../notas/ginasios-reais.md`. A posição no mapa é aproximada à localidade.
- Começam sem reviews nem afluência: são as pessoas que as criam.
- Tudo o que tem a etiqueta **demo** (os ginásios inventados, Espanha e França, as pessoas, conversas e sessões de exemplo) é fictício e serve para mostrar como a app funciona. O botão **Mostrar demo** esconde ou mostra esse conteúdo.

## Limites do plano Free do Supabase

- 500 MB de base de dados, 50 000 utilizadores ativos por mês, 1 GB de ficheiros, 2 projetos.
- **O projeto entra em pausa depois de uma semana sem uso.** Antes de uma apresentação, abre o site ou o painel do Supabase para o acordar (em **Project overview** há um botão para retomar).
- O plano Pro custa a partir de 25 dólares por mês e não é preciso para um projeto de faculdade.

## Se algo não funcionar

- **"Não foi possível..." ao publicar:** confirma que correste o `supabase/schema.sql` inteiro e que o `config.js` tem o URL e a chave certos.
- **Não chega o email de confirmação:** vê o passo 4.
- **O link do email abre "localhost":** vê o passo 6.
- **O site abre mas continua com login a fingir:** o `config.js` está vazio ou não foi enviado para o Netlify.
