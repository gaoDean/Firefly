using System;
using System.Collections.Generic;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text;
using UnityEngine;

namespace Firefly
{
    public class ComputeManager
    {
        private ComputeShader computeShader;
        private int kernelHandle;

        private ComputeBuffer inputBuffer;
        private ComputeBuffer outputBuffer;
        private ComputeBuffer indicesBuffer;

        public ComputeManager(ComputeShader shader)
        {
            computeShader = shader;
            kernelHandle = computeShader.FindKernel("CSMain");
        }

        public void Dispatch(Mesh mesh, Material material, Transform transform)
        {
            if (mesh == null)
            {
                return;
            }

            int[] indices = mesh.triangles;
            Vector3[] vertices = mesh.vertices;
            Vector3[] normals = mesh.normals;
            Vector2[] uvs = mesh.uv;

            if (indicesBuffer == null || indicesBuffer.count != indices.Length)
            {
                ReleaseBuffers();
                indicesBuffer = new ComputeBuffer(indices.Length, sizeof(int));
                indicesBuffer.SetData(indices);

                outputBuffer = new ComputeBuffer(indices.Length * 2 * 6, Marshal.SizeOf(typeof(GS_DATA)), ComputeBufferType.Append);

                GS_INPUT[] input = new GS_INPUT[vertices.Length];
                Matrix4x4 worldToLocal = transform.worldToLocalMatrix;
                Matrix4x4 localToWorld = transform.localToWorldMatrix;
                Vector3 velocity = material.GetVector("_Velocity");
                Matrix4x4 airstreamVP = material.GetMatrix("_AirstreamVP");

                for (int i = 0; i < vertices.Length; i++)
                {
                    Vector3 positionWS = localToWorld.MultiplyPoint3x4(vertices[i]);
                    Vector4 airstreamPosition = airstreamVP * new Vector4(positionWS.x, positionWS.y, positionWS.z, 1.0f);

                    input[i] = new GS_INPUT
                    {
                        position = vertices[i],
                        normal = worldToLocal.MultiplyVector(normals[i]).normalized,
                        uv = uvs[i],
                        positionWS = positionWS,
                        airstreamNDC = airstreamPosition / airstreamPosition.w,
                        velocityOS = worldToLocal.MultiplyVector(velocity).normalized,
                        normalOS = normals[i],
                        viewDir = (Camera.main.transform.position - positionWS).normalized
                    };
                }

                inputBuffer = new ComputeBuffer(vertices.Length, Marshal.SizeOf(typeof(GS_INPUT)));
                inputBuffer.SetData(input);
            }

            outputBuffer.SetCounterValue(0);

            computeShader.SetBuffer(kernelHandle, "input", inputBuffer);
            computeShader.SetBuffer(kernelHandle, "output", outputBuffer);
            computeShader.SetBuffer(kernelHandle, "indices", indicesBuffer);

            int threadGroups = Mathf.CeilToInt(indices.Length / 3.0f / 64.0f);
            computeShader.Dispatch(kernelHandle, threadGroups, 1, 1);

            material.SetBuffer("input", outputBuffer);
        }

        public void SetShaderUniforms(Material material)
        {
            computeShader.SetFloat("_FxState", material.GetFloat("_FxState"));
            computeShader.SetFloat("_AngleOfAttack", material.GetFloat("_AngleOfAttack"));
            computeShader.SetInt("_Hdr", material.GetInt("_Hdr"));
            computeShader.SetInt("_UnityEditor", material.GetInt("_UnityEditor"));
            computeShader.SetInt("_VertexSamples", material.GetInt("_VertexSamples"));
            computeShader.SetFloat("_LengthMultiplier", material.GetFloat("_LengthMultiplier"));
            computeShader.SetFloat("_TrailAlphaMultiplier", material.GetFloat("_TrailAlphaMultiplier"));
            computeShader.SetFloat("_BlueMultiplier", material.GetFloat("_BlueMultiplier"));
            computeShader.SetFloat("_SideMultiplier", material.GetFloat("_SideMultiplier"));
            computeShader.SetFloat("_OpacityMultiplier", material.GetFloat("_OpacityMultiplier"));
            computeShader.SetFloat("_WrapOpacityMultiplier", material.GetFloat("_WrapOpacityMultiplier"));
            computeShader.SetFloat("_WrapFresnelModifier", material.GetFloat("_WrapFresnelModifier"));
            computeShader.SetFloat("_StreakProbability", material.GetFloat("_StreakProbability"));
            computeShader.SetFloat("_StreakThreshold", material.GetFloat("_StreakThreshold"));
            computeShader.SetVector("_SecondaryColor", material.GetVector("_SecondaryColor"));
            computeShader.SetVector("_PrimaryColor", material.GetVector("_PrimaryColor"));
            computeShader.SetVector("_TertiaryColor", material.GetVector("_TertiaryColor"));
            computeShader.SetVector("_StreakColor", material.GetVector("_StreakColor"));
            computeShader.SetVector("_LayerColor", material.GetVector("_LayerColor"));
            computeShader.SetVector("_LayerStreakColor", material.GetVector("_LayerStreakColor"));
            computeShader.SetVector("_RandomnessFactor", material.GetVector("_RandomnessFactor"));

            computeShader.SetVector("_Velocity", material.GetVector("_Velocity"));
            computeShader.SetMatrix("_AirstreamVP", material.GetMatrix("_AirstreamVP"));
            computeShader.SetVector("_ModelScale", material.GetVector("_ModelScale"));
            computeShader.SetVector("_EnvelopeScaleFactor", material.GetVector("_EnvelopeScaleFactor"));

            computeShader.SetMatrix("UNITY_MATRIX_VP", Camera.main.projectionMatrix * Camera.main.worldToCameraMatrix);

            computeShader.SetTexture(kernelHandle, "_AirstreamTex", material.GetTexture("_AirstreamTex"));
            computeShader.SetTexture(kernelHandle, "_NoiseTex", material.GetTexture("_NoiseTex"));
            computeShader.SetTexture(kernelHandle, "_DitherTex", material.GetTexture("_DitherTex"));

        }

        public void ReleaseBuffers()
        {
            if (inputBuffer != null)
            {
                inputBuffer.Release();
                inputBuffer = null;
            }

            if (outputBuffer != null)
            {
                outputBuffer.Release();
                outputBuffer = null;
            }

            if (indicesBuffer != null)
            {
                indicesBuffer.Release();
                indicesBuffer = null;
            }
        }
    }

    [StructLayout(LayoutKind.Sequential)]
    struct GS_INPUT
    {
        public Vector4 position;
        public Vector3 normal;
        public Vector2 uv;
        public Vector3 positionWS;
        public Vector4 airstreamNDC;
        public Vector3 velocityOS;
        public Vector3 normalOS;
        public Vector3 viewDir;
    };

    [StructLayout(LayoutKind.Sequential)]
    struct GS_DATA
    {
        public Vector4 position;
        public Vector4 color;
        public Vector3 positionWS;
        public Vector3 positionOS;
        public Vector4 screenPos;
        public Vector2 trailPos;
        public float layer;
        public Vector4 airstreamNDC;
    };
}
