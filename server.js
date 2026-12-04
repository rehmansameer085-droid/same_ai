import express from 'express';
import cors from 'cors';
import dotenv from 'dotenv';
import OpenAI from 'openai';
dotenv.config();
const app = express();
app.use(cors());
app.use(express.json({limit:'10mb'}));
const client = new OpenAI({apiKey: process.env.OPENAI_API_KEY});
app.get('/health', (_req,res)=>res.json({ok:true,service:'SAM AI'}));
app.post('/chat', async (req,res)=>{
  try {
    if (!process.env.OPENAI_API_KEY || !process.env.CHAT_MODEL) return res.status(503).json({error:'Backend is not configured'});
    const message = String(req.body?.message || '').slice(0,12000);
    if (!message.trim()) return res.status(400).json({error:'Message is required'});
    const response = await client.responses.create({model:process.env.CHAT_MODEL,input:message});
    res.json({reply:response.output_text || 'I could not create a response.'});
  } catch (e) { console.error(e); res.status(500).json({error:'Assistant request failed'}); }
});
const port = process.env.PORT || 3000;
app.listen(port, ()=>console.log(`SAM AI backend listening on ${port}`));
