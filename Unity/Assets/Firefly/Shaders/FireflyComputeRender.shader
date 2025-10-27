Shader "Firefly/ComputeRender"
{
    Properties
    {
    }
    SubShader
    {
        Tags { "RenderType"="Transparent" "Queue"="Transparent" }
        LOD 100
        Cull Off
        ZWrite Off
        Blend SrcAlpha One

        Pass
        {
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag

            #include "UnityCG.cginc"
            #include "CommonFunctions.cginc"

            struct GS_DATA
            {
	            float4 position;
	            half4 color;
	            float3 positionWS;
	            float3 positionOS;
	            float4 screenPos;
	            float2 trailPos;
	            float layer;
	            float4 airstreamNDC;
            };

            StructuredBuffer<GS_DATA> input;

            struct appdata
            {
                float4 vertex : POSITION;
            };

            struct v2f
            {
                float4 vertex : SV_POSITION;
                half4 color : COLOR;
	            float3 positionWS : TEXCOORD1;
	            float3 positionOS : TEXCOORD2;
	            float4 screenPos : TEXCOORD4;
	            float2 trailPos : TEXCOORD6;
	            float layer : TEXCOORD7;
	            float4 airstreamNDC : TEXCOORD8;
            };

            v2f vert (uint id : SV_VertexID)
            {
                v2f o;
                GS_DATA i = input[id];

                o.vertex = i.position;
                o.color = i.color;
                o.positionWS = i.positionWS;
                o.positionOS = i.positionOS;
                o.screenPos = i.screenPos;
                o.trailPos = i.trailPos;
                o.layer = i.layer;
                o.airstreamNDC = i.airstreamNDC;
                return o;
            }

            half4 frag (v2f IN) : SV_Target
            {
                float4 c = IN.color;

	            clip(IN.layer);

	            float entrySpeed = _EntryStrength / 4000 - 0.08 * _FxState;
	            float speedScalar = saturate(lerp(0, 2.5, entrySpeed));

	            float2 circleCoord = GetAirstreamNDC(normalize(IN.positionOS));
	            float angle = atan2(circleCoord.y, circleCoord.x);

	            float2 trailPos = 1 - IN.trailPos;
	            float trailPosScalar0 = pow(trailPos.y, 2);
	            float trailPosScalar1 = 0.2;
	            float trailPosScalar = lerp(trailPosScalar0, trailPosScalar1, IN.layer);
	            float invTrailPosScalar = 1 - trailPosScalar;

	            float2 scrollScale = float2(lerp(0.6, 0.1, IN.layer), lerp(-8, -0.2, IN.layer));
	            float2 timeOffset = float2(_Time.y * scrollScale.x, _Time.y * scrollScale.y * (entrySpeed + 0.5));
	            float2 scale0 = float2(0.1, 2);
	            float2 scale1 = float2(lerp(1, 0.2, trailPosScalar0 + 0.5), lerp(1, 0.1, trailPosScalar0 + 0.5));
	            float2 uv = lerp(scale0, scale1, IN.layer) * trailPos + float2(angle, 0) - timeOffset;

	            float noise = NoiseStatic(uv, lerp(3, 2, IN.layer)) * speedScalar * trailPosScalar;
	            float noiseSign = lerp(1, -1, IN.layer);

	            noise = max(0, noise);

	            float alpha0 = saturate(c.a + noise * 0.05);
	            float alpha1 = saturate(c.a - (noise * c.a * 7));

	            float scalar0 = (0.1 + invTrailPosScalar * 0.05);
	            float scalar1 = 1 - trailPosScalar0;

	            c.a = lerp(alpha0, alpha1, IN.layer) * lerp(scalar0, scalar1, IN.layer) * _OpacityMultiplier * lerp(1.0, _WrapOpacityMultiplier, IN.layer);

	            float c_a = saturate(c.a);
	            c.rgb *= lerp(c_a * 1.3, 1.0, _Hdr);
	            c.a = lerp(1, c_a, _Hdr);

	            float DitheringGrain = 0.5 / 255.0;
	            float dither = _DitherTex.SampleLevel(sampler_DitherTex, IN.screenPos.xy / _ScreenParams.xy * 500 + _Time.x, 0).r * trailPos.y;
	            float3 cd = lerp(c.rgb, dither, DitheringGrain);
	            c.rgb = lerp(cd + (-DitheringGrain / 4), c.rgb, _Hdr);

                return c;
            }
            ENDCG
        }
    }
}
