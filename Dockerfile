# Stage 1: Build the static Next.js export
FROM node:22-alpine AS builder
WORKDIR /app

COPY package.json package-lock.json ./
RUN npm ci

COPY next.config.mjs tsconfig.json postcss.config.mjs eslint.config.mjs ./
COPY src/ src/
COPY public/ public/

ARG NEXT_PUBLIC_SUPABASE_URL
ARG NEXT_PUBLIC_SUPABASE_ANON_KEY
ENV NEXT_PUBLIC_SUPABASE_URL=$NEXT_PUBLIC_SUPABASE_URL
ENV NEXT_PUBLIC_SUPABASE_ANON_KEY=$NEXT_PUBLIC_SUPABASE_ANON_KEY

# ZNLY-656: never build a site whose Services menu cannot load.
RUN test -n "$NEXT_PUBLIC_SUPABASE_URL" || { echo 'NEXT_PUBLIC_SUPABASE_URL is empty' >&2; exit 1; }; \
    test -n "$NEXT_PUBLIC_SUPABASE_ANON_KEY" || { echo 'NEXT_PUBLIC_SUPABASE_ANON_KEY is empty' >&2; exit 1; }

RUN npm run build

# Stage 2: Serve with Nginx
FROM nginx:alpine
RUN rm /etc/nginx/conf.d/default.conf
COPY nginx/static.conf /etc/nginx/conf.d/default.conf
COPY --from=builder /app/out/ /usr/share/nginx/html/

EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]
