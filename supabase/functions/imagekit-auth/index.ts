import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.49.1';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

const PUBLIC_KEY = Deno.env.get('IMAGEKIT_PUBLIC_KEY') ?? 'public_q4QWut4SZwMji8O7Q7YyKi2aDA4=';
const URL_ENDPOINT = Deno.env.get('IMAGEKIT_URL_ENDPOINT') ?? 'https://ik.imagekit.io/a453vle4f';

function json(data: unknown, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}

async function hmacSha1Hex(secret: string, message: string): Promise<string> {
  const enc = new TextEncoder();
  const key = await crypto.subtle.importKey(
    'raw',
    enc.encode(secret),
    { name: 'HMAC', hash: 'SHA-1' },
    false,
    ['sign'],
  );
  const sig = await crypto.subtle.sign('HMAC', key, enc.encode(message));
  return Array.from(new Uint8Array(sig))
    .map((b) => b.toString(16).padStart(2, '0'))
    .join('');
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }
  if (req.method !== 'POST') {
    return json({ error: 'Method not allowed' }, 405);
  }

  try {
    const privateKey = Deno.env.get('IMAGEKIT_PRIVATE_KEY');
    if (!privateKey) {
      return json({ error: 'ImageKit private key is not configured on the server.' }, 500);
    }

    const authHeader = req.headers.get('Authorization') ?? '';
    if (!authHeader.startsWith('Bearer ')) {
      return json({ error: 'Missing Authorization header' }, 401);
    }

    const supabaseUrl = Deno.env.get('SUPABASE_URL') ?? '';
    const supabaseAnonKey = Deno.env.get('SUPABASE_ANON_KEY') ?? '';
    const supabase = createClient(supabaseUrl, supabaseAnonKey, {
      global: { headers: { Authorization: authHeader } },
    });

    const { data: userData, error: userErr } = await supabase.auth.getUser();
    if (userErr || !userData?.user) {
      return json({ error: 'Invalid or expired session' }, 401);
    }
    const userId = userData.user.id;

    const body = await req.json().catch(() => ({}));
    const action = typeof body.action === 'string' ? body.action : 'auth';

    if (action === 'auth') {
      const listingId = typeof body.listingId === 'string' ? body.listingId.trim() : '';
      if (!listingId) {
        return json({ error: 'listingId is required' }, 400);
      }

      // Verify ownership of the listing (RLS enforces seller_id = auth.uid() or returns null).
      const { data: listing, error: listingErr } = await supabase
        .from('listings')
        .select('id, seller_id')
        .eq('id', listingId)
        .maybeSingle();

      if (listingErr || !listing) {
        return json({ error: 'Listing not found' }, 404);
      }
      if (listing.seller_id !== userId) {
        return json({ error: 'Forbidden: you do not own this listing' }, 403);
      }

      const token = crypto.randomUUID();
      const expire = Math.floor(Date.now() / 1000) + 180; // 3-minute short-lived upload signature
      const signature = await hmacSha1Hex(privateKey, token + expire);
      const folder = `/listing-images/${userId}/${listingId}`;

      return json({
        token,
        expire,
        signature,
        publicKey: PUBLIC_KEY,
        urlEndpoint: URL_ENDPOINT,
        folder,
      });
    }

    if (action === 'delete') {
      const fileIds = Array.isArray(body.fileIds)
        ? body.fileIds.filter((id: unknown): id is string => typeof id === 'string' && id.trim().length > 0)
        : [];
      const listingId = typeof body.listingId === 'string' ? body.listingId.trim() : '';

      if (fileIds.length === 0) {
        return json({ deleted: 0 });
      }
      if (listingId) {
        const { data: listing } = await supabase
          .from('listings')
          .select('id, seller_id')
          .eq('id', listingId)
          .maybeSingle();

        if (!listing || listing.seller_id !== userId) {
          return json({ error: 'Forbidden: you do not own this listing' }, 403);
        }
      }

      const basicAuth = btoa(`${privateKey}:`);
      let deleted = 0;
      const failed: string[] = [];

      for (const fileId of fileIds) {
        // Double-check file belongs to this user when metadata exists in DB.
        const { data: imgRow } = await supabase
          .from('listing_images')
          .select('owner_id')
          .eq('file_id', fileId)
          .maybeSingle();

        if (imgRow && imgRow.owner_id !== userId) {
          failed.push(fileId);
          continue;
        }

        const resp = await fetch(`https://api.imagekit.io/v1/files/${encodeURIComponent(fileId)}`, {
          method: 'DELETE',
          headers: { Authorization: `Basic ${basicAuth}` },
        });
        if (resp.ok || resp.status === 404) {
          deleted += 1;
        } else {
          failed.push(fileId);
        }
      }

      return json({ deleted, failed });
    }

    return json({ error: 'Unknown action' }, 400);
  } catch (err) {
    console.error('imagekit-auth error:', err);
    return json({ error: 'Internal server error' }, 500);
  }
});
